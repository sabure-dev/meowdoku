import 'package:material_ui/material_ui.dart';

import 'app/meowdoku_shell.dart';
import 'app/theme/app_theme.dart';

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
      home: const MeowdokuShell(),
    );
  }
}
