import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:meowdoku/app/theme/app_theme.dart';
import 'package:meowdoku/core/storage/app_progress_store.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/game/presentation/game_screen.dart';
import 'package:meowdoku/features/home/home_screen.dart';
import 'package:meowdoku/features/levels/levels_screen.dart';
import 'package:meowdoku/features/pets/pet_collection_sheet.dart';
import 'package:meowdoku/features/profile/avatar_frame.dart';
import 'package:meowdoku/features/profile/profile_sheet.dart';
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
    await tester.pump(const Duration(milliseconds: 300));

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

  testWidgets('SettingsSheet toggles soft mode and quick-start option',
      (tester) async {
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

    expect(settings.skipHomeToGame, isFalse);
    await tester.ensureVisible(find.text('Сразу запускать уровень'));
    await tester.tap(find.text('Сразу запускать уровень'));
    await tester.pumpAndSettle();
    expect(settings.skipHomeToGame, isTrue);
  });

  testWidgets('PetCollectionSheet switches active pet skin', (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: PetCollectionSheet(settings: settings)),
      ),
    );
    await tester.pumpAndSettle();

    expect(settings.activeSkin.id, 'cat');
    await tester.tap(find.text('Британец'));
    await tester.pumpAndSettle();
    expect(settings.activeSkin.id, 'british');
  });

  testWidgets('Restart button asks for confirmation and clear button is gone',
      (tester) async {
    final puzzle = PuzzleGenerator().generate(id: 1, size: 5);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: GameScreen(initialPuzzle: puzzle),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Очистить'), findsNothing);
    await tester.ensureVisible(find.text('Заново'));
    await tester.tap(find.text('Заново'));
    await tester.pumpAndSettle();

    expect(find.text('Начать заново?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Отмена'));
    await tester.pumpAndSettle();
    expect(find.text('Начать заново?'), findsNothing);
  });

  testWidgets('ProfileSheet updates nickname and avatar frame', (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: ProfileSheet(settings: settings)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Мурзик');
    await tester.ensureVisible(find.text('Радуга'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Радуга'));
    await tester.tap(find.text('Сохранить профиль'));
    await tester.pumpAndSettle();

    expect(settings.profileName, 'Мурзик');
    expect(settings.profileFrame, AvatarFrame.rainbow);
  });

  test('Daily streak increments cleanly on consecutive days', () {
    final yesterday = AppSettingsController.dateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    final active = AppSettingsController(
      initial: SavedProgress(
        dailyStreak: 4,
        bestStreak: 4,
        lastPlayedDate: yesterday,
      ),
    );
    expect(active.currentStreak, 4);
    expect(active.playedToday, isFalse);
    active.dispose();

    final expired = AppSettingsController(
      initial: SavedProgress(
        dailyStreak: 4,
        bestStreak: 4,
        lastPlayedDate: AppSettingsController.dateKey(
          DateTime.now().subtract(const Duration(days: 3)),
        ),
      ),
    );
    expect(expired.currentStreak, 0);
    expect(expired.bestStreak, 4);
    expired.dispose();
  });

  test('Daily challenge and multiplayer completions maintain daily streak',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final yesterday = AppSettingsController.dateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    final daily = AppSettingsController(
      initial: SavedProgress(
        dailyStreak: 2,
        bestStreak: 2,
        lastPlayedDate: yesterday,
      ),
    );
    await daily.recordDailyCompleted(levelScore: 100);
    expect(daily.currentStreak, 3);
    expect(daily.dailyCompletedToday, isTrue);
    expect(daily.playedToday, isTrue);
    daily.dispose();

    final mp = AppSettingsController(
      initial: SavedProgress(
        dailyStreak: 5,
        bestStreak: 5,
        lastPlayedDate: yesterday,
      ),
    );
    await mp.recordMultiplayerCompleted(campaignLevelId: 1, earnedScore: 80);
    expect(mp.currentStreak, 6);
    expect(mp.playedToday, isTrue);
    expect(mp.isLevelCompleted(1), isTrue);
    mp.dispose();
  });
}
