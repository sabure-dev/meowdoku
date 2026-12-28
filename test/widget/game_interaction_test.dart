import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meowdoku/app/theme/app_theme.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/game/presentation/game_screen.dart';
import 'package:meowdoku/features/game/presentation/widgets/puzzle_board.dart';

void main() {
  final puzzle = Puzzle(
    id: 1,
    size: 4,
    regions: const <List<int>>[
      <int>[0, 0, 1, 1],
      <int>[2, 2, 1, 1],
      <int>[2, 3, 3, 3],
      <int>[2, 3, 3, 3],
    ],
    solution: const <int>[1, 3, 0, 2],
    difficulty: Difficulty.easy,
  );

  testWidgets('single tap toggles X and double tap places pet', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: GameScreen(initialPuzzle: puzzle),
      ),
    );
    await tester.pumpAndSettle();

    final boardRect = tester.getRect(find.byType(PuzzleBoard));
    // Grid starts below the 34px tracker tab and 6px padding.
    final gridLeft = boardRect.left + 6;
    final gridTop = boardRect.top + 34 + 6;
    final gridWidth = boardRect.width - 12;
    final cellWidth = gridWidth / 4;

    Offset centerOf(int r, int c) => Offset(
      gridLeft + (c + 0.5) * cellWidth,
      gridTop + (r + 0.5) * cellWidth,
    );

    // Single tap on (0,0) places an X.
    await tester.tapAt(centerOf(0, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('cross')), findsOneWidget);

    // Wait beyond double-tap window, then double-tap solution cell (0,1).
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tapAt(centerOf(0, 1));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(centerOf(0, 1));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey<String>('pet')), findsOneWidget);
    // Score counter increased from 0.
    expect(find.text('0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swipe across tiles paints multiple X marks', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: GameScreen(initialPuzzle: puzzle),
      ),
    );
    await tester.pumpAndSettle();

    final boardRect = tester.getRect(find.byType(PuzzleBoard));
    final gridLeft = boardRect.left + 6;
    final gridTop = boardRect.top + 34 + 6;
    final gridWidth = boardRect.width - 12;
    final cellWidth = gridWidth / 4;

    Offset centerOf(int r, int c) => Offset(
      gridLeft + (c + 0.5) * cellWidth,
      gridTop + (r + 0.5) * cellWidth,
    );

    final gesture = await tester.startGesture(centerOf(0, 0));
    await gesture.moveTo(centerOf(0, 1));
    await gesture.moveTo(centerOf(0, 2));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('cross')), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
