import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../core/pets/pet_media_widgets.dart';
import '../../core/pets/pet_skin.dart';
import '../achievements/achievements.dart';
import '../settings/app_settings_controller.dart';
import 'activity_calendar_card.dart';
import 'avatar_frame.dart';
import 'postcards_sheet.dart';

/// Bottom sheet for customizing the player profile (nickname, avatar, frame)
/// and viewing daily streak stats.
class ProfileSheet extends StatefulWidget {
  const ProfileSheet({
    super.key,
    required this.settings,
  });

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProfileSheet(settings: settings),
    );
  }

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<ProfileSheet> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nameController;
  late String _avatarSkinId;
  Uint8List? _avatarBytes;
  late AvatarFrame _frame;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.settings.profileName);
    _avatarSkinId = widget.settings.profileAvatarSkinId;
    _avatarBytes = widget.settings.profileAvatarBytes;
    _frame = widget.settings.profileFrame;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _avatarBytes = bytes;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Не удалось загрузить фото: $e');
    }
  }

  Future<void> _save() async {
    await widget.settings.saveProfile(
      name: _nameController.text,
      avatarSkinId: _avatarSkinId,
      avatarBytes: _avatarBytes,
      frame: _frame,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final theme = widget.settings.activeTheme;
    final previewSkin = PetSkins.byId(
      _avatarSkinId,
      customSkin: widget.settings.customSkin,
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Профиль',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: ProfileAvatar(
                frame: _frame,
                skin: previewSkin,
                customBytes: _avatarBytes,
                size: 88,
                borderWidth: 4.5,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StreakBadge(
                    icon: Icons.local_fire_department_rounded,
                    color: widget.settings.playedToday
                        ? const Color(0xFFFF7A18)
                        : theme.textSecondary,
                    value: '${widget.settings.currentStreak} дн.',
                    label: 'Серия',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakBadge(
                    icon: Icons.emoji_events_rounded,
                    color: const Color(0xFFDE9537),
                    value: '${widget.settings.bestStreak} дн.',
                    label: 'Рекорд',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StreakBadge(
                    icon: Icons.ac_unit_rounded,
                    color: const Color(0xFF4EA6E8),
                    value: '${widget.settings.streakFreezes}',
                    label: 'Заморозка',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _StatsGrid(settings: widget.settings, themeColor: theme.textPrimary, subColor: theme.textSecondary, cardColor: theme.surfaceSoft),
            const SizedBox(height: 12),
            ActivityCalendarCard(settings: widget.settings),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => PostcardsSheet.show(context, widget.settings),
                icon: const Icon(Icons.photo_library_rounded, size: 18),
                label: const Text(
                  'Коллекция открыток',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Достижения',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final a in Achievements.all)
                  Builder(
                    builder: (_) {
                      final done = Achievements.isUnlocked(
                        a.id,
                        widget.settings.statsSnapshot,
                      );
                      return Tooltip(
                        message: a.rewardLabel != null
                            ? '${a.description} (награда: ${a.rewardLabel})'
                            : a.description,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: done
                                ? a.color.withValues(alpha: 0.16)
                                : theme.surfaceSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: done
                                  ? a.color.withValues(alpha: 0.5)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                a.icon,
                                size: 15,
                                color: done
                                    ? a.color
                                    : theme.textSecondary.withValues(alpha: 0.45),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                a.title,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: done
                                      ? theme.textPrimary
                                      : theme.textSecondary.withValues(alpha: 0.55),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Никнейм',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Аватар',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final skin in PetSkins.all)
                  ChoiceChip(
                    avatar: PetHeadWidget(skin: skin, size: 22),
                    label: Text(skin.displayName),
                    selected: _avatarBytes == null && _avatarSkinId == skin.id,
                    onSelected: (_) {
                      setState(() {
                        _avatarSkinId = skin.id;
                        _avatarBytes = null;
                      });
                    },
                  ),
                ActionChip(
                  avatar: Icon(
                    _avatarBytes != null
                        ? Icons.check_circle_rounded
                        : Icons.add_a_photo_rounded,
                    size: 18,
                  ),
                  label: Text(_avatarBytes != null ? 'Своё фото' : 'Фото'),
                  onPressed: _pickPhoto,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Рамка',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final frame in AvatarFrame.values)
                  GestureDetector(
                    onTap: () => setState(() => _frame = frame),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(colors: frame.colors),
                        border: Border.all(
                          color: _frame == frame
                              ? theme.textPrimary
                              : Colors.transparent,
                          width: 2.2,
                        ),
                      ),
                      child: Text(
                        frame.labelRu,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          shadows: <Shadow>[
                            Shadow(
                              color: Color(0x55000000),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                ),
              ),
            ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _save,
                    child: const Text(
                      'Сохранить профиль',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.settings,
    required this.themeColor,
    required this.subColor,
    required this.cardColor,
  });

  final AppSettingsController settings;
  final Color themeColor;
  final Color subColor;
  final Color cardColor;

  String _fmtBest(int? sec) {
    if (sec == null) return '—';
    final m = sec ~/ 60;
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final items = <(String, String)>[
      ('Пройдено', '${settings.completedLevels.length}'),
      ('Без ошибок', '${settings.flawlessPercent}%'),
      ('Лучшее', _fmtBest(settings.overallBestTimeSeconds)),
      ('Питомцев', '${settings.totalPetsPlaced}'),
    ];
    return Row(
      children: <Widget>[
        for (var i = 0; i < items.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    items[i].$2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: themeColor,
                    ),
                  ),
                  Text(
                    items[i].$1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: subColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
