import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/app/theme/app_theme.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/game/presentation/game_screen.dart';

void main() {
  testWidgets('GameScreen renders rules, tracker and 9x9 board without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final puzzle = PuzzleGenerator(random: Random(7)).generate(id: 27, size: 9);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: GameScreen(initialPuzzle: puzzle),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Уровень'), findsOneWidget);
    expect(find.text('27'), findsOneWidget);
    expect(find.text('Очки'), findsOneWidget);
    expect(find.text('1 кошка на\nцвет'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GameScreen renders cleanly on compact 360x640 phone screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final puzzle = PuzzleGenerator(random: Random(3)).generate(id: 1, size: 5);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: GameScreen(initialPuzzle: puzzle),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
