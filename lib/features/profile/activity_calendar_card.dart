import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';

/// Compact 10-week Duolingo/GitHub-style **Activity Calendar & Heatmap** plus
/// personal best times per board size (`5×5..10×10`).
class ActivityCalendarCard extends StatelessWidget {
  const ActivityCalendarCard({
    super.key,
    required this.settings,
  });

  final AppSettingsController settings;

  static String _fmtTime(int sec) {
    final m = sec ~/ 60;
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = settings.activeTheme;
    final counts = settings.activityCounts;
    final today = DateTime.now();
    // Show 10 full columns (70 days) ending on today's column.
    const weeks = 10;
    final totalDays = weeks * 7;
    final todayKey = AppSettingsController.dateKey(today);
    final activeDays = counts.values.where((v) => v > 0).length;

    Color cellColor(int n) {
      if (n <= 0) return theme.textSecondary.withValues(alpha: 0.12);
      if (n == 1) return const Color(0xFFB7E4C7);
      if (n == 2) return const Color(0xFF74C69D);
      return const Color(0xFF40916C);
    }

    final start = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: totalDays - 1));
    final bestTimes = settings.bestTimeSecondsBySize;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.calendar_month_rounded,
                size: 17,
                color: Color(0xFF40916C),
              ),
              const SizedBox(width: 6),
              Text(
                'Календарь активности',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$activeDays дн. всего',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 4.0;
              final size = ((constraints.maxWidth - gap * (weeks - 1)) / weeks)
                  .clamp(10.0, 22.0);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: List<Widget>.generate(weeks, (col) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List<Widget>.generate(7, (row) {
                      final day = start.add(Duration(days: col * 7 + row));
                      final key = AppSettingsController.dateKey(day);
                      final count = counts[key] ??
                          (key == todayKey && settings.playedToday ? 1 : 0);
                      final isToday = key == todayKey;
                      return Padding(
                        padding: EdgeInsets.only(bottom: row == 6 ? 0 : gap),
                        child: Tooltip(
                          message: '$key: $count ур.',
                          child: Container(
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                              color: cellColor(count),
                              borderRadius: BorderRadius.circular(4),
                              border: isToday
                                  ? Border.all(
                                      color: theme.accent,
                                      width: 1.8,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                }),
              );
            },
          ),
          if (bestTimes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              'Рекорды по времени',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final size in <int>[5, 6, 7, 8, 9, 10])
                  if (bestTimes[size] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$size×$size  ${_fmtTime(bestTimes[size]!)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
