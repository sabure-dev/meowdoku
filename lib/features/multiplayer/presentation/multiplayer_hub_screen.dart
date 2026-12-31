import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/pets/pet_skin.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../cat_house/cat_house_screen.dart';
import '../../cat_house/send_gift_sheet.dart';
import '../../game/domain/domain.dart';
import '../../profile/avatar_frame.dart';
import '../../settings/account_sheet.dart';
import '../../settings/app_settings_controller.dart';
import '../models/mp_models.dart';
import '../multiplayer_repository.dart';
import 'multiplayer_game_screen.dart';

/// Hub screen for Multiplayer rooms (Co-op / Versus / Campaign), Friends, and Leaderboard.
class MultiplayerHubScreen extends StatefulWidget {
  const MultiplayerHubScreen({
    super.key,
    required this.repository,
    required this.settings,
    this.campaignLevels = const <Puzzle>[],
    this.feedback,
    this.embedded = false,
  });

  final MultiplayerRepository repository;
  final AppSettingsController settings;
  final List<Puzzle> campaignLevels;
  final FeedbackService? feedback;
  final bool embedded;

  @override
  State<MultiplayerHubScreen> createState() => _MultiplayerHubScreenState();
}

class _MultiplayerHubScreenState extends State<MultiplayerHubScreen> {
  final TextEditingController _roomCodeController = TextEditingController();
  final TextEditingController _friendCodeController = TextEditingController();
  final PuzzleGenerator _generator = PuzzleGenerator();

  int _tabIndex = 0;
  bool _friendsOnlyLeaderboard = false;
  int _leaderboardSort = 0; // 0 = score, 1 = streak, 2 = levels
  bool _loading = true;
  int _selectedSize = 6;
  late int _selectedCampaignLevelId;
  String? _statusMessage;

  int _lastAccountRevision = 0;
  PlayerProfileSummary? _me;
  List<FriendRelation> _relations = const <FriendRelation>[];
  List<PlayerProfileSummary> _leaderboard = const <PlayerProfileSummary>[];

  @override
  void initState() {
    super.initState();
    _selectedCampaignLevelId = widget.settings.lastLevelId;
    _lastAccountRevision = widget.settings.accountRevision;
    widget.settings.addListener(_onSettingsChanged);
    _init();
  }

  void _onSettingsChanged() {
    if (widget.settings.accountRevision != _lastAccountRevision) {
      _lastAccountRevision = widget.settings.accountRevision;
      if (mounted) {
        setState(() => _loading = true);
        _init();
      }
    }
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    _roomCodeController.dispose();
    _friendCodeController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final me = await widget.repository.ensureSignedIn(
      nickname: widget.settings.profileName,
      avatarSkinId: widget.settings.profileAvatarSkinId,
      frameId: widget.settings.profileFrame.name,
      totalScore: widget.settings.totalScore,
      completedCount: widget.settings.completedLevels.length,
      dailyStreak: widget.settings.currentStreak,
      avatarB64: widget.settings.profileAvatarB64,
    );
    await _reloadSocialData(me: me);
  }

  Future<void> _reloadSocialData({PlayerProfileSummary? me}) async {
    final relations = await widget.repository.fetchFriendRelations();
    final board = await widget.repository.fetchLeaderboard(
      friendsOnly: _friendsOnlyLeaderboard,
    );
    if (!mounted) return;
    setState(() {
      if (me != null) _me = me;
      _relations = relations;
      _leaderboard = board;
      _loading = false;
    });
  }

  Future<void> _reloadLeaderboard(bool friendsOnly) async {
    final board = await widget.repository.fetchLeaderboard(
      friendsOnly: friendsOnly,
    );
    if (!mounted) return;
    setState(() {
      _friendsOnlyLeaderboard = friendsOnly;
      _leaderboard = board;
    });
  }

  Future<void> _addFriend() async {
    final code = _friendCodeController.text.trim();
    if (code.isEmpty) return;
    final added = await widget.repository.addFriendByCode(code);
    if (!mounted) return;
    if (added == null) {
      setState(() => _statusMessage = 'Игрок с кодом "$code" не найден.');
      return;
    }
    _friendCodeController.clear();
    await _reloadSocialData();
    if (!mounted) return;
    setState(() => _statusMessage = 'Заявка отправлена: ${added.nickname}!');
  }

  Future<void> _acceptFriend(PlayerProfileSummary profile) async {
    await widget.repository.acceptFriend(profile.id);
    await _reloadSocialData();
    if (!mounted) return;
    setState(() => _statusMessage = '${profile.nickname} теперь в друзьях!');
  }

  Future<void> _confirmRemoveFriend(
    PlayerProfileSummary profile, {
    required bool isRequest,
  }) async {
    if (!isRequest) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: widget.settings.activeTheme.surface,
          title: Text('Удалить ${profile.nickname}?'),
          content: const Text('Игрок будет удалён из списка друзей.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Удалить'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await widget.repository.removeFriend(profile.id);
    await _reloadSocialData();
  }

  Future<void> _createRoom(RoomMode mode, {bool campaign = false}) async {
    Puzzle puzzle;
    int? campaignLevelId;

    if (campaign && widget.campaignLevels.isNotEmpty) {
      final idx = widget.campaignLevels.indexWhere(
        (p) => p.id == _selectedCampaignLevelId,
      );
      puzzle = widget.campaignLevels[idx >= 0 ? idx : 0];
      campaignLevelId = puzzle.id;
    } else {
      puzzle = _generator.generate(
        id: DateTime.now().millisecondsSinceEpoch % 10000,
        size: _selectedSize,
        allowSingleCell: false,
        requireLogical: true,
      );
    }

    final room = await widget.repository.createRoom(
      mode: mode,
      puzzle: puzzle,
      campaignLevelId: campaignLevelId,
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiplayerGameScreen(
          room: room,
          repository: widget.repository,
          settings: widget.settings,
          campaignLevels: widget.campaignLevels,
          feedback: widget.feedback,
        ),
      ),
    );
    if (mounted) await _reloadSocialData();
  }

  Future<void> _joinRoom() async {
    final code = _roomCodeController.text.trim().toUpperCase();
    if (code.isEmpty) return;
    final room = await widget.repository.joinRoom(code);
    if (!mounted) return;
    if (room == null) {
      setState(() => _statusMessage = 'Комната "$code" не найдена.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiplayerGameScreen(
          room: room,
          repository: widget.repository,
          settings: widget.settings,
          campaignLevels: widget.campaignLevels,
          feedback: widget.feedback,
        ),
      ),
    );
    if (mounted) await _reloadSocialData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final incomingCount = _relations
        .where((r) => r.status == FriendRelationStatus.pendingIncoming)
        .length;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: <Widget>[
                      if (!widget.embedded)
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: theme.surface,
                            shape: BoxShape.circle,
                            boxShadow: AppTheme.softShadow,
                          ),
                          child: IconButton(
                            onPressed: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                            },
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppColors.iconPrimary,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 42),
                      Expanded(
                        child: Text(
                          'Онлайн',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: theme.surface,
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: IconButton(
                              tooltip: 'Единый аккаунт',
                              onPressed: () =>
                                  AccountSheet.show(context, widget.settings),
                              icon: Icon(
                                widget.settings.accountSnapshot.isLinked
                                    ? Icons.verified_user_rounded
                                    : Icons.manage_accounts_rounded,
                                color: widget.settings.accountSnapshot.isLinked
                                    ? const Color(0xFF4C9A6A)
                                    : AppColors.iconPrimary,
                                size: 22,
                              ),
                            ),
                          ),
                          if (!widget.settings.accountSnapshot.isLinked)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: theme.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.surface,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<int>(
                    segments: <ButtonSegment<int>>[
                      const ButtonSegment<int>(
                        value: 0,
                        icon: Icon(Icons.sports_esports_rounded, size: 17),
                        label: Text('Играть'),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: const Icon(Icons.group_rounded, size: 17),
                        label: Text(
                          incomingCount > 0 ? 'Друзья ($incomingCount)' : 'Друзья',
                        ),
                      ),
                      const ButtonSegment<int>(
                        value: 2,
                        icon: Icon(Icons.leaderboard_rounded, size: 17),
                        label: Text('Лидеры'),
                      ),
                    ],
                    selected: <int>{_tabIndex},
                    onSelectionChanged: (s) {
                      final next = s.first;
                      setState(() {
                        _tabIndex = next;
                        _statusMessage = null;
                      });
                      if (next == 1) {
                        _reloadSocialData();
                      } else if (next == 2) {
                        _reloadLeaderboard(_friendsOnlyLeaderboard);
                      }
                    },
                  ),
                ),
                if (_statusMessage != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      _statusMessage!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.accent,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : switch (_tabIndex) {
                          0 => _buildPlayTab(),
                          1 => _buildFriendsTab(),
                          _ => _buildLeaderboardTab(),
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayTab() {
    final theme = widget.settings.activeTheme;
    final maxLevel = widget.campaignLevels.isEmpty
        ? 1000
        : widget.campaignLevels.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        if (widget.campaignLevels.isNotEmpty) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.subtleShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Кампания вместе с другом',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Проходите уровни подряд (1..$maxLevel) друг за другом',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Text(
                      'Старт с уровня:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _selectedCampaignLevelId > 1
                          ? () => setState(() => _selectedCampaignLevelId--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text(
                      '$_selectedCampaignLevelId',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: theme.accent,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _selectedCampaignLevelId < maxLevel
                          ? () => setState(() => _selectedCampaignLevelId++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4FA29A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () =>
                            _createRoom(RoomMode.coop, campaign: true),
                        icon: const Icon(Icons.handshake_rounded, size: 18),
                        label: const Text('Кооп'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.accent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () =>
                            _createRoom(RoomMode.versus, campaign: true),
                        icon: const Icon(Icons.timer_rounded, size: 18),
                        label: const Text('Гонка'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'Быстрая случайная игра',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: theme.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final sz in <int>[5, 6, 7, 8, 9])
              ChoiceChip(
                label: Text('$sz×$sz'),
                selected: _selectedSize == sz,
                onSelected: (_) => setState(() => _selectedSize = sz),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'Кооп (вместе)',
          subtitle: 'Решайте одно общее поле с другом в реальном времени',
          icon: Icons.handshake_rounded,
          color: const Color(0xFF4FA29A),
          onTap: () => _createRoom(RoomMode.coop),
        ),
        const SizedBox(height: 10),
        _ModeCard(
          title: 'Гонка (кто быстрее)',
          subtitle: 'Одинаковый уровень — побеждает самый быстрый игрок',
          icon: Icons.timer_rounded,
          color: const Color(0xFFDE9537),
          onTap: () => _createRoom(RoomMode.versus),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Войти по коду комнаты',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _roomCodeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: 'Например: CAT942',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _joinRoom,
                    child: const Text('Войти'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFriendsTab() {
    final theme = widget.settings.activeTheme;
    final myCode = _me?.friendCode ?? 'MEOW-0000';
    final incoming = _relations
        .where((r) => r.status == FriendRelationStatus.pendingIncoming)
        .toList(growable: false);
    final outgoing = _relations
        .where((r) => r.status == FriendRelationStatus.pendingOutgoing)
        .toList(growable: false);
    final accepted = _relations
        .where((r) => r.status == FriendRelationStatus.accepted)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ваш код друга',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary,
                      ),
                    ),
                    Text(
                      myCode,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: myCode));
                  setState(() => _statusMessage = 'Код $myCode скопирован!');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _friendCodeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Код друга (MEOW-1234)',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: Colors.white,
              ),
              onPressed: _addFriend,
              child: const Text('Добавить'),
            ),
          ],
        ),
        if (incoming.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Входящие заявки (${incoming.length})',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final rel in incoming) ...<Widget>[
            _PlayerRow(
              player: rel.profile,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF4FA29A),
                    ),
                    tooltip: 'Принять',
                    onPressed: () => _acceptFriend(rel.profile),
                    icon: const Icon(Icons.check_rounded, size: 18),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: 'Отклонить',
                    onPressed: () =>
                        _confirmRemoveFriend(rel.profile, isRequest: true),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (outgoing.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Text(
            'Отправленные заявки (${outgoing.length})',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (final rel in outgoing) ...<Widget>[
            _PlayerRow(
              player: rel.profile,
              trailing: TextButton(
                onPressed: () =>
                    _confirmRemoveFriend(rel.profile, isRequest: true),
                child: const Text('Отменить'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 16),
        Text(
          'Мои друзья (${accepted.length})',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: theme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (accepted.isEmpty)
          Text(
            'Пока нет друзей. Поделитесь кодом $myCode или добавьте друга выше.',
            style: TextStyle(fontSize: 12.5, color: theme.textSecondary),
          ),
        for (final rel in accepted) ...<Widget>[
          _PlayerRow(
            player: rel.profile,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: 'Отправить посылку',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE4E8),
                    foregroundColor: const Color(0xFFD85B7B),
                  ),
                  onPressed: () async {
                    final ok = await SendGiftSheet.show(
                      context,
                      settings: widget.settings,
                      friendId: rel.profile.id,
                      friendName: rel.profile.nickname,
                    );
                    if (ok == true && mounted) {
                      setState(
                        () => _statusMessage =
                            'Посылка для ${rel.profile.nickname} отправлена! 🎁',
                      );
                    }
                  },
                  icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                ),
                const SizedBox(width: 2),
                IconButton.filledTonal(
                  tooltip: 'В гости в Кото-дом',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF2DF),
                    foregroundColor: const Color(0xFFB36E18),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CatHouseScreen(
                          settings: widget.settings,
                          feedback: widget.feedback,
                          visitFriendId: rel.profile.id,
                          visitFriendName: rel.profile.nickname,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.cottage_rounded, size: 18),
                ),
                IconButton(
                  tooltip: 'Удалить из друзей',
                  onPressed: () =>
                      _confirmRemoveFriend(rel.profile, isRequest: false),
                  icon: const Icon(
                    Icons.person_remove_outlined,
                    size: 19,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildLeaderboardTab() {
    final sorted = List<PlayerProfileSummary>.from(_leaderboard)
      ..sort((a, b) => switch (_leaderboardSort) {
        1 => b.dailyStreak.compareTo(a.dailyStreak),
        2 => b.completedCount.compareTo(a.completedCount),
        _ => b.totalScore.compareTo(a.totalScore),
      });

    return RefreshIndicator(
      onRefresh: () => _reloadLeaderboard(_friendsOnlyLeaderboard),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ChoiceChip(
                label: const Text('Топ мира'),
                selected: !_friendsOnlyLeaderboard,
                onSelected: (_) => _reloadLeaderboard(false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Друзья'),
                selected: _friendsOnlyLeaderboard,
                onSelected: (_) => _reloadLeaderboard(true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (final item in const <(int, String)>[
                (0, 'Очки'),
                (1, 'Серия 🔥'),
                (2, 'Уровни'),
              ]) ...<Widget>[
                if (item.$1 > 0) const SizedBox(width: 6),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(item.$2, style: const TextStyle(fontSize: 11.5)),
                  selected: _leaderboardSort == item.$1,
                  onSelected: (_) =>
                      setState(() => _leaderboardSort = item.$1),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < sorted.length; i++) ...<Widget>[
            _PlayerRow(player: sorted[i], rank: i + 1),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    this.rank,
    this.trailing,
  });

  final PlayerProfileSummary player;
  final int? rank;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final skin = PetSkins.byId(player.avatarSkinId);
    final frame = AvatarFrame.byName(player.frameId);
    final rankColor = switch (rank) {
      1 => const Color(0xFFD99B1F),
      2 => const Color(0xFF8C96A3),
      3 => const Color(0xFFB57242),
      _ => AppColors.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: player.isMe ? const Color(0xFFFFF2DF) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Row(
        children: <Widget>[
          if (rank != null) ...<Widget>[
            SizedBox(
              width: 24,
              child: Text(
                '#$rank',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: rankColor,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          ProfileAvatar(
            frame: frame,
            skin: skin,
            customBytes: player.avatarBytes,
            size: 38,
            borderWidth: 2.5,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  player.isMe ? '${player.nickname} (вы)' : player.nickname,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Уровней: ${player.completedCount}  •  ${player.friendCode}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: Color(0xFFFF7A18),
                ),
                Text(
                  '${player.dailyStreak}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFF7A18),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${player.totalScore}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
