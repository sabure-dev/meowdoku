import 'package:material_ui/material_ui.dart';

import 'app/meowdoku_shell.dart';

void main() {
  runApp(const MeowdokuApp());
}

class MeowdokuApp extends StatelessWidget {
  const MeowdokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MeowdokuShell();
  }
}
