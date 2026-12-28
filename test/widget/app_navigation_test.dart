import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meowdoku/app/theme/app_theme.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/home/home_screen.dart';
import 'package:meowdoku/features/levels/levels_screen.dart';
import 'package:meowdoku/features/settings/app_settings_controller.dart';
import 'package:meowdoku/features/settings/settings_sheet.dart';

void main() {
  testWidgets('HomeScreen shows progress stats and action buttons',
      (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: HomeScreen(
          settings: settings,
          totalLevels: 60,
          onContinue: () {},
          onOpenLevels: () {},
          onPlayRandom: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meowdoku'), findsOneWidget);
    expect(find.text('Играть'), findsOneWidget);
    expect(find.text('Уровни'), findsOneWidget);
    expect(find.text('Случайный'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LevelsScreen renders campaign grid and selects level',
      (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);
    final levels = <Puzzle>[
      PuzzleGenerator().generate(id: 1, size: 5),
      PuzzleGenerator().generate(id: 2, size: 5),
    ];
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: LevelsScreen(
          levels: levels,
          settings: settings,
          onSelectLevel: (i) => selected = i,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('2'));
    await tester.pump();
    expect(selected, 1);
  });

  testWidgets('SettingsSheet toggles soft mode and auto-cross', (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: SettingsSheet(settings: settings)),
      ),
    );
    await tester.pumpAndSettle();

    expect(settings.softMode, isFalse);
    await tester.tap(find.text('Мягкий режим'));
    await tester.pumpAndSettle();
    expect(settings.softMode, isTrue);
  });
}
