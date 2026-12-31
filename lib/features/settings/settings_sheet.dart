import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../core/update/app_update_service.dart';
import '../../core/update/update_dialog.dart';
import '../game/presentation/tutorial_dialog.dart';
import '../pets/pet_collection_sheet.dart';
import 'account_sheet.dart';
import 'app_settings_controller.dart';
import 'theme_editor_sheet.dart';

/// Modal bottom sheet with gameplay preferences and progress reset.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.settings,
  });

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsSheet(settings: settings),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Сбросить прогресс?'),
        content: const Text(
          'Пройденные уровни и набранные очки будут очищены.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await settings.resetProgress();
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _showTransferDialog(BuildContext context) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: settings.activeTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Перенос прогресса',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Скопируйте код на одном устройстве (например, в браузере) и вставьте на другом (APK или iPhone). Объединяются все уровни, стрик, лапки и Кото-дом!',
              style: TextStyle(fontSize: 12.5, height: 1.35),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () async {
                final code = settings.exportTransferCode();
                await Clipboard.setData(ClipboardData(text: code));
                if (dCtx.mounted) {
                  Navigator.of(dCtx).pop();
                }
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Код переноса скопирован! Вставьте его на другом устройстве.',
                      ),
                    ),
                  );
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Скопировать мой код'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Вставьте код MEOW1:…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 11.5),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('Закрыть'),
          ),
          FilledButton(
            onPressed: () async {
              final ok = await settings.importTransferCode(controller.text);
              if (dCtx.mounted) {
                Navigator.of(dCtx).pop();
              }
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Прогресс и Кото-дом успешно объединены! 🐾'
                          : 'Не удалось прочитать код — проверьте, что скопирован целиком.',
                    ),
                  ),
                );
            },
            child: const Text('Восстановить'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.ruleCellEmpty,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Настройки',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Авто-крестики (X)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Закрывать строку, столбец, соседей и цвет питомца',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.autoCrossEnabled,
                  onChanged: settings.setAutoCrossEnabled,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Мягкий режим',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Ошибки подсвечиваются, но рыбки не тратятся',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.softMode,
                  onChanged: settings.setSoftMode,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Показывать правила',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.showRules,
                  onChanged: settings.setShowRules,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Сразу запускать уровень',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'При открытии игры сразу переходить к текущему уровню',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.skipHomeToGame,
                  onChanged: settings.setSkipHomeToGame,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: <Widget>[
                      const Text(
                        'Стиль плиток:',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text(
                          'Керамика 3D',
                          style: TextStyle(fontSize: 12),
                        ),
                        selected: settings.isCeramicTiles,
                        onSelected: (_) => settings.setTileStyle('ceramic'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text(
                          'Плоские',
                          style: TextStyle(fontSize: 12),
                        ),
                        selected: !settings.isCeramicTiles,
                        onSelected: (_) => settings.setTileStyle('flat'),
                      ),
                    ],
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Двухшаговые подсказки',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Сначала намёк на область, вторым нажатием — точная клетка',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.twoStepHints,
                  onChanged: settings.setTwoStepHints,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Авто-тема (как в системе)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Светлая днём, тёмная «Ночь» при тёмном режиме телефона',
                    style: TextStyle(fontSize: 12),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.followSystemTheme,
                  onChanged: settings.setFollowSystemTheme,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Звуковые эффекты',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.soundEnabled,
                  onChanged: settings.setSoundEnabled,
                ),
                if (settings.soundEnabled)
                  Slider(
                    value: settings.sfxVolume,
                    activeColor: const Color(0xFFDE9537),
                    onChanged: settings.setSfxVolume,
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Фоновая музыка',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.musicEnabled,
                  onChanged: settings.setMusicEnabled,
                ),
                if (settings.musicEnabled) ...<Widget>[
                  Slider(
                    value: settings.musicVolume,
                    activeColor: const Color(0xFFDE9537),
                    onChanged: settings.setMusicVolume,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: <Widget>[
                        const SizedBox(width: 4),
                        const Text(
                          'Мелодия:',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: const Text(
                            'Шкатулка',
                            style: TextStyle(fontSize: 12),
                          ),
                          selected: settings.bgmMode != 'rain',
                          onSelected: (_) => settings.setBgmMode('music_box'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text(
                            'Калимба',
                            style: TextStyle(fontSize: 12),
                          ),
                          selected: settings.bgmMode == 'rain',
                          onSelected: (_) => settings.setBgmMode('rain'),
                        ),
                      ],
                    ),
                  ),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Вибрация',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  activeThumbColor: const Color(0xFFDE9537),
                  value: settings.hapticsEnabled,
                  onChanged: settings.setHapticsEnabled,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.pets_rounded),
                  title: const Text(
                    'Коллекция питомцев',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    settings.activeSkin.displayName,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    PetCollectionSheet.show(context, settings);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.palette_rounded),
                  title: const Text(
                    'Темы оформления',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    settings.activeTheme.name,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    ThemeEditorSheet.show(context, settings);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.school_rounded),
                  title: const Text(
                    'Как играть (обучение)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    TutorialDialog.show(context, settings);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    settings.accountSnapshot.isLinked
                        ? Icons.verified_user_rounded
                        : Icons.manage_accounts_rounded,
                    color: settings.accountSnapshot.isLinked
                        ? const Color(0xFF4C9A6A)
                        : null,
                  ),
                  title: const Text(
                    'Единый аккаунт и облако',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    settings.accountSnapshot.isLinked
                        ? 'Подключён: ${settings.accountSnapshot.displayLogin}'
                        : 'Один ID, друзья и лидерборд на всех устройствах',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    final navContext = Navigator.of(context).context;
                    Navigator.of(context).pop();
                    AccountSheet.show(
                      navContext,
                      settings,
                      onOpenTransferCode: () => _showTransferDialog(navContext),
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sync_alt_rounded),
                  title: const Text(
                    'Резервный код (офлайн)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Копия уровней и Кото-дома без привязки аккаунта',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showTransferDialog(context),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text(
                    'Проверить обновления',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Текущая версия: v${AppVersion.name} (${AppVersion.buildNumber})',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final release = await AppUpdateService.checkForUpdate();
                    if (!context.mounted) return;
                    if (release != null) {
                      Navigator.of(context).pop();
                      UpdateAvailableDialog.show(
                        context,
                        release: release,
                        skin: settings.activeSkin,
                      );
                    } else {
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'У вас установлена последняя версия Meowdoku 🐾',
                            ),
                          ),
                        );
                    }
                  },
                ),
                const Divider(height: 20),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Center(
                    child: Text(
                      'v${AppVersion.name}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9A8B80),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => _confirmReset(context),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                    label: const Text(
                      'Сбросить прогресс',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
