import 'package:material_ui/material_ui.dart';

import 'app/theme/app_theme.dart';
import 'features/game/presentation/game_screen.dart';

void main() {
  runApp(const MeowdokuApp());
}

class MeowdokuApp extends StatelessWidget {
  const MeowdokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meowdoku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const GameScreen(),
    );
  }
}
