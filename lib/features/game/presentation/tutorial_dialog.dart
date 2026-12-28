import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/pets/animated_pet_head.dart';
import '../../../core/pets/pet_skin.dart';
import '../../settings/app_settings_controller.dart';

/// Cozy 3-step interactive onboarding tutorial shown once on first launch
/// (and re-openable from Settings → «Как играть»).
class TutorialDialog extends StatefulWidget {
  const TutorialDialog({super.key, required this.settings});

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TutorialDialog(settings: settings),
    );
  }

  @override
  State<TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<TutorialDialog> {
  int _step = 0; // 0 = tap X, 1 = double-tap pet, 2 = swipe / rules done
  bool _crossedDemo = false;
  bool _petDemo = false;

  void _finish() {
    widget.settings.setHasSeenTutorial(true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final skin = widget.settings.activeSkin;
    final theme = widget.settings.activeTheme;

    return Dialog(
      backgroundColor: theme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Как играть',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${_step + 1}/3',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_step == 0) _buildStepTap(),
            if (_step == 1) _buildStepPet(skin),
            if (_step == 2) _buildStepRules(skin),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                TextButton(
                  onPressed: _finish,
                  child: const Text('Пропустить'),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDE9537),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (_step < 2) {
                      setState(() => _step++);
                    } else {
                      _finish();
                    }
                  },
                  child: Text(_step < 2 ? 'Дальше' : 'Понятно!'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepTap() {
    return Column(
      children: <Widget>[
        GestureDetector(
          onTap: () => setState(() => _crossedDemo = !_crossedDemo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: const Color(0xFF6BC0EF),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _crossedDemo
                    ? const Color(0xFF1B8A4E)
                    : const Color(0xFFDE9537),
                width: 3,
              ),
            ),
            child: Center(
              child: _crossedDemo
                  ? const Icon(Icons.close_rounded, color: Colors.white, size: 48)
                  : const Text(
                      'ТАП',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _crossedDemo
              ? 'Отлично! Так вы зачёркиваете лишние клетки. А свайпом можно зачеркнуть сразу линию!'
              : 'Нажмите на клетку один раз, чтобы поставить крестик (X), где питомца точно нет.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textPrimary,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildStepPet(PetSkin skin) {
    return Column(
      children: <Widget>[
        GestureDetector(
          onDoubleTap: () => setState(() => _petDemo = !_petDemo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: const Color(0xFF87C572),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _petDemo
                    ? const Color(0xFF1B8A4E)
                    : const Color(0xFFDE9537),
                width: 3,
              ),
            ),
            child: Center(
              child: _petDemo
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: AnimatedPetHead(skin: skin),
                    )
                  : const Text(
                      '2× ТАП',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _petDemo
              ? 'Супер! Питомец на месте. По желанию авто-X сразу закроет его строку, столбец, соседей и цвет.'
              : 'Дважды тапните по клетке, чтобы поселить сюда питомца.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textPrimary,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildStepRules(PetSkin skin) {
    return Column(
      children: <Widget>[
        SizedBox(
          width: 64,
          height: 64,
          child: AnimatedPetHead(skin: skin),
        ),
        const SizedBox(height: 10),
        const Text(
          'Всего 3 правила:\n'
          '• 1 питомец в каждом цвете\n'
          '• 1 питомец в каждой строке и столбце\n'
          '• Питомцы не касаются (даже по диагонали)',
          textAlign: TextAlign.left,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
