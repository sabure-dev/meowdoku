import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/pets/pet_skin.dart';
import '../../game/domain/domain.dart';
import '../../profile/avatar_frame.dart';
import '../../settings/app_settings_controller.dart';
import '../models/mp_models.dart';
import '../multiplayer_repository.dart';
import 'multiplayer_game_screen.dart';

/// Hub screen for Multiplayer rooms (Co-op / Versus), Friends, and Leaderboard.
class MultiplayerHubScreen extends StatefulWidget {
  const MultiplayerHubScreen({
    super.key,
    required this.repository,
    required this.settings,
  });

  final MultiplayerRepository repository;
  final AppSettingsController settings;

  @override
  State<MultiplayerHubScreen> createState() => _MultiplayerHubScreenState();
}

class _MultiplayerHubScreenState extends State<MultiplayerHubScreen> {
  final TextEditingController _roomCodeController = TextEditingController();
  final TextEditingController _friendCodeController = TextEditingController();
  final PuzzleGenerator _generator = PuzzleGenerator();

  int _tabIndex = 0;
  bool _friendsOnlyLeaderboard = false;
  bool _loading = true;
  int _selectedSize = 6;
  String? _statusMessage;

  PlayerProfileSummary? _me;
  List<PlayerProfileSummary> _friends = const <PlayerProfileSummary>[];
  List<PlayerProfileSummary> _leaderboard = const <PlayerProfileSummary>[];

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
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
    );
    final friends = await widget.repository.fetchFriends();
    final board = await widget.repository.fetchLeaderboard(
      friendsOnly: _friendsOnlyLeaderboard,
    );
    if (!mounted) return;
    setState(() {
      _me = me;
      _friends = friends;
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
      setState(() => _statusMessage = 'Друг с кодом "$code" не найден.');
      return;
    }
    _friendCodeController.clear();
    final friends = await widget.repository.fetchFriends();
    final board = await widget.repository.fetchLeaderboard(
      friendsOnly: _friendsOnlyLeaderboard,
    );
    if (!mounted) return;
    setState(() {
      _friends = friends;
      _leaderboard = board;
      _statusMessage = 'Добавлен друг: ${added.nickname}!';
    });
  }

  Future<void> _createRoom(RoomMode mode) async {
    final puzzle = _generator.generate(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      size: _selectedSize,
      allowSingleCell: false,
      requireLogical: true,
    );
    final room = await widget.repository.createRoom(mode: mode, puzzle: puzzle);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiplayerGameScreen(
          room: room,
          repository: widget.repository,
          settings: widget.settings,
        ),
      ),
    );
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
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
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.iconPrimary,
                          ),
                        ),
                      ),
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
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: widget.repository.isOnlineBackend
                          ? const Color(0xFFE4F4E7)
                          : const Color(0xFFFFF2DF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          widget.repository.isOnlineBackend
                              ? Icons.cloud_done_rounded
                              : Icons.science_outlined,
                          size: 15,
                          color: widget.repository.isOnlineBackend
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFB45309),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.repository.isOnlineBackend
                              ? 'Supabase подключён'
                              : 'Демо-режим (готов к Supabase)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: widget.repository.isOnlineBackend
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<int>(
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(
                        value: 0,
                        icon: Icon(Icons.sports_esports_rounded, size: 17),
                        label: Text('Играть'),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: Icon(Icons.group_rounded, size: 17),
                        label: Text('Друзья'),
                      ),
                      ButtonSegment<int>(
                        value: 2,
                        icon: Icon(Icons.leaderboard_rounded, size: 17),
                        label: Text('Лидеры'),
                      ),
                    ],
                    selected: <int>{_tabIndex},
                    onSelectionChanged: (s) {
                      setState(() {
                        _tabIndex = s.first;
                        _statusMessage = null;
                      });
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
                          0 => _buildPlayTab(theme),
                          1 => _buildFriendsTab(theme),
                          _ => _buildLeaderboardTab(theme),
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayTab(dynamic theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        Text(
          'Размер поля',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: widget.settings.activeTheme.textSecondary,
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
        const SizedBox(height: 16),
        _ModeCard(
          title: 'Кооп (вместе)',
          subtitle: 'Решайте одно общее поле с другом в реальном времени',
          icon: Icons.handshake_rounded,
          color: const Color(0xFF4FA29A),
          onTap: () => _createRoom(RoomMode.coop),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'Гонка (кто быстрее)',
          subtitle: 'Одинаковый уровень — побеждает самый быстрый игрок',
          icon: Icons.timer_rounded,
          color: const Color(0xFFDE9537),
          onTap: () => _createRoom(RoomMode.versus),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.settings.activeTheme.surface,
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
                  color: widget.settings.activeTheme.textPrimary,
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
                      backgroundColor: widget.settings.activeTheme.accent,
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

  Widget _buildFriendsTab(dynamic theme) {
    final myCode = _me?.friendCode ?? 'MEOW-0000';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.settings.activeTheme.surface,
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
                        color: widget.settings.activeTheme.textSecondary,
                      ),
                    ),
                    Text(
                      myCode,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: widget.settings.activeTheme.textPrimary,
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
                backgroundColor: widget.settings.activeTheme.accent,
                foregroundColor: Colors.white,
              ),
              onPressed: _addFriend,
              child: const Text('Добавить'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final friend in _friends) ...<Widget>[
          _PlayerRow(player: friend, theme: widget.settings.activeTheme),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildLeaderboardTab(dynamic theme) {
    return ListView(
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
        const SizedBox(height: 12),
        for (var i = 0; i < _leaderboard.length; i++) ...<Widget>[
          _PlayerRow(
            player: _leaderboard[i],
            rank: i + 1,
            theme: widget.settings.activeTheme,
          ),
          const SizedBox(height: 8),
        ],
      ],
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
    required this.theme,
    this.rank,
  });

  final PlayerProfileSummary player;
  final dynamic theme;
  final int? rank;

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
        color: player.isMe
            ? const Color(0xFFFFF2DF)
            : AppColors.surface,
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
          ProfileAvatar(frame: frame, skin: skin, size: 38, borderWidth: 2.5),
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
