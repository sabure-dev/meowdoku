import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/pets/animated_pet_head.dart';
import '../../core/ui/clay_widgets.dart';
import '../pets/pet_collection_sheet.dart';
import '../profile/avatar_frame.dart';
import '../profile/profile_sheet.dart';
import '../settings/app_settings_controller.dart';
import '../settings/settings_sheet.dart';

/// Cozy landing screen with player profile (top-left), daily streak, and CTA.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.totalLevels,
    required this.onContinue,
    required this.onOpenLevels,
    required this.onPlayRandom,
    this.onOpenDaily,
    this.onOpenOnline,
    this.onOpenCatHouse,
    this.onOpenStarBattle,
    this.onOpenMarathon,
    this.onOpenRaidDemo,
  });

  final AppSettingsController settings;
  final int totalLevels;
  final VoidCallback onContinue;
  final VoidCallback onOpenLevels;
  final VoidCallback onPlayRandom;
  final VoidCallback? onOpenDaily;
  final VoidCallback? onOpenOnline;
  final VoidCallback? onOpenCatHouse;
  final VoidCallback? onOpenStarBattle;
  final VoidCallback? onOpenMarathon;
  final VoidCallback? onOpenRaidDemo;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final skin = settings.activeSkin;
        final theme = settings.activeTheme;
        final completed = settings.completedLevels.length;
        final hasProgress = completed > 0;
        final streak = settings.currentStreak;
        final playedToday = settings.playedToday;

        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                      Row(
                        children: <Widget>[
                          GestureDetector(
                            onTap: () => ProfileSheet.show(context, settings),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ProfileAvatar(
                                  frame: settings.profileFrame,
                                  skin: settings.profileAvatarSkin,
                                  customBytes: settings.profileAvatarBytes,
                                  size: 46,
                                  borderWidth: 3,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      settings.profileName,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Профиль',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: theme.surface,
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: IconButton(
                              onPressed: () =>
                                  SettingsSheet.show(context, settings),
                              tooltip: 'Настройки',
                              icon: const Icon(
                                Icons.settings_rounded,
                                color: AppColors.iconPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => PetCollectionSheet.show(context, settings),
                        behavior: HitTestBehavior.translucent,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            AnimatedPetHead(
                              skin: skin,
                              size: 152,
                              seed: 1,
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: theme.accent,
                                  shape: BoxShape.circle,
                                  boxShadow: AppTheme.subtleShadow,
                                ),
                                child: const Icon(
                                  Icons.pets_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Meowdoku',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: theme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Уютная логическая головоломка',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: theme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: AppTheme.subtleShadow,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: <Widget>[
                            _MiniStat(
                              label: 'Пройдено',
                              value: '$completed/$totalLevels',
                              themeColor: theme.textPrimary,
                              labelColor: theme.textSecondary,
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              color: AppColors.ruleCellEmpty,
                            ),
                            _MiniStat(
                              label: 'Очки',
                              value: '${settings.totalScore}',
                              themeColor: theme.textPrimary,
                              labelColor: theme.textSecondary,
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              color: AppColors.ruleCellEmpty,
                            ),
                            _StreakStat(
                              streak: streak,
                              playedToday: playedToday,
                              labelColor: theme.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        child: ClayButton(
                          background: theme.accent,
                          borderRadius: 20,
                          lipHeight: 4.5,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          onTap: onContinue,
                          child: Center(
                            child: Text(
                              hasProgress
                                  ? 'Продолжить  •  Ур. ${settings.lastLevelId}'
                                  : 'Играть',
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _SecondaryCardButton(
                              icon: Icons.grid_view_rounded,
                              label: 'Уровни',
                              surfaceColor: theme.surface,
                              textColor: theme.textPrimary,
                              onTap: onOpenLevels,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SecondaryCardButton(
                              icon: Icons.shuffle_rounded,
                              label: 'Случайный',
                              surfaceColor: theme.surface,
                              textColor: theme.textPrimary,
                              onTap: onPlayRandom,
                            ),
                          ),
                        ],
                      ),
                      if (onOpenDaily != null) ...<Widget>[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: _DailyChallengeButton(
                            completed: settings.dailyCompletedToday,
                            surfaceColor: theme.surface,
                            textColor: theme.textPrimary,
                            accentColor: theme.accent,
                            onTap: onOpenDaily!,
                          ),
                        ),
                      ],
                      if (onOpenCatHouse != null || onOpenStarBattle != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            if (onOpenCatHouse != null)
                              Expanded(
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: <Widget>[
                                    _SecondaryCardButton(
                                      icon: Icons.cottage_rounded,
                                      label: 'Кото-дом (${settings.paws})',
                                      surfaceColor: const Color(0xFFFFF4DE),
                                      textColor: const Color(0xFF7D4E1D),
                                      onTap: onOpenCatHouse!,
                                    ),
                                    if (settings.canClaimDailyRoomGift)
                                      Positioned(
                                        right: -3,
                                        top: -4,
                                        child: Container(
                                          width: 12,
                                          height: 12,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFFF5A5F),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            if (onOpenCatHouse != null &&
                                onOpenStarBattle != null)
                              const SizedBox(width: 10),
                            if (onOpenStarBattle != null)
                              Expanded(
                                child: _SecondaryCardButton(
                                  icon: Icons.grid_goldenratio_rounded,
                                  label: 'Испытания 2x',
                                  surfaceColor: const Color(0xFFF3ECFF),
                                  textColor: const Color(0xFF5D3F90),
                                  onTap: onOpenStarBattle!,
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (onOpenMarathon != null) ...<Widget>[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: _SecondaryCardButton(
                            icon: Icons.bolt_rounded,
                            label: 'Кошачий экспресс  •  3 ур. (+90 🐾)',
                            surfaceColor: const Color(0xFFEAF7EE),
                            textColor: const Color(0xFF2D6A4F),
                            onTap: onOpenMarathon!,
                          ),
                        ),
                      ],
                      if (onOpenRaidDemo != null) ...<Widget>[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: _SecondaryCardButton(
                            icon: Icons.sports_esports_rounded,
                            label: 'Кото-поход  •  Демо боссов и гачи',
                            surfaceColor: const Color(0xFFFFF1E6),
                            textColor: const Color(0xFF9C4221),
                            onTap: onOpenRaidDemo!,
                          ),
                        ),
                      ],
                      if (onOpenOnline != null) ...<Widget>[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: _SecondaryCardButton(
                            icon: Icons.public_rounded,
                            label: 'Онлайн • Друзья и Лидеры',
                            surfaceColor: theme.surface,
                            textColor: theme.textPrimary,
                            onTap: onOpenOnline!,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            ),
            ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.themeColor,
    required this.labelColor,
  });

  final String label;
  final String value;
  final Color themeColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: themeColor,
          ),
        ),
      ],
    );
  }
}

class _StreakStat extends StatelessWidget {
  const _StreakStat({
    required this.streak,
    required this.playedToday,
    required this.labelColor,
  });

  final int streak;
  final bool playedToday;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final flameColor = playedToday
        ? const Color(0xFFFF7A18)
        : (streak > 0 ? const Color(0xFFD9A16B) : const Color(0xFFB5A49B));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'Серия',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.local_fire_department_rounded,
              size: 20,
              color: flameColor,
            ),
            const SizedBox(width: 2),
            Text(
              '$streak',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: flameColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DailyChallengeButton extends StatelessWidget {
  const _DailyChallengeButton({
    required this.completed,
    required this.surfaceColor,
    required this.textColor,
    required this.accentColor,
    required this.onTap,
  });

  final bool completed;
  final Color surfaceColor;
  final Color textColor;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final size = switch (now.weekday) {
      DateTime.monday || DateTime.tuesday => 6,
      DateTime.wednesday || DateTime.thursday => 7,
      DateTime.friday || DateTime.saturday => 8,
      _ => 9,
    };

    return Container(
      decoration: BoxDecoration(
        color: completed ? const Color(0xFFE7F2E2) : surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: completed
              ? const Color(0xFF5D9E4E)
              : accentColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: <Widget>[
                Icon(
                  completed
                      ? Icons.check_circle_rounded
                      : Icons.calendar_today_rounded,
                  size: 20,
                  color: completed ? const Color(0xFF5D9E4E) : accentColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    completed
                        ? 'Ежедневный челлендж пройден!'
                        : 'Ежедневный челлендж • $size×$size',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),
                if (!completed)
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                    color: Color(0xFFFF7A18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryCardButton extends StatelessWidget {
  const _SecondaryCardButton({
    required this.icon,
    required this.label,
    required this.surfaceColor,
    required this.textColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color surfaceColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 20, color: AppColors.iconPrimary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
