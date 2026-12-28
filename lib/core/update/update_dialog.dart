import 'package:material_ui/material_ui.dart';

import '../pets/animated_pet_head.dart';
import '../pets/pet_skin.dart';
import 'app_update_service.dart';

/// Cozy in-app update dialog that downloads the APK directly inside Meowdoku
/// with live progress and opens the native Android installer (zero browser!).
class UpdateAvailableDialog extends StatefulWidget {
  const UpdateAvailableDialog({
    super.key,
    required this.release,
    required this.skin,
  });

  final AppReleaseInfo release;
  final PetSkin skin;

  static Future<void> show(
    BuildContext context, {
    required AppReleaseInfo release,
    required PetSkin skin,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !release.forceUpdate,
      builder: (_) => PopScope(
        canPop: !release.forceUpdate,
        child: UpdateAvailableDialog(release: release, skin: skin),
      ),
    );
  }

  @override
  State<UpdateAvailableDialog> createState() => _UpdateAvailableDialogState();
}

class _UpdateAvailableDialogState extends State<UpdateAvailableDialog> {
  bool _downloading = false;
  int _received = 0;
  int _total = -1;
  String? _statusNote;

  Future<void> _startUpdate() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _received = 0;
      _total = -1;
      _statusNote = 'Подготовка загрузки…';
    });

    final result = await AppUpdateService.downloadAndInstall(
      url: widget.release.downloadUrl,
      onProgress: (received, total) {
        if (!mounted) return;
        setState(() {
          _received = received;
          _total = total;
          final recMb = (received / (1024 * 1024)).toStringAsFixed(1);
          if (total > 0) {
            final totMb = (total / (1024 * 1024)).toStringAsFixed(1);
            final pct = ((received / total) * 100).clamp(0, 100).round();
            _statusNote = 'Скачиваю: $recMb / $totMb МБ ($pct%)';
          } else {
            _statusNote = 'Скачиваю: $recMb МБ…';
          }
        });
      },
    );

    if (!mounted) return;
    if (result == 'ok') {
      setState(() {
        _downloading = false;
        _statusNote = 'Открываю установщик…';
      });
      if (!widget.release.forceUpdate) {
        Navigator.of(context).pop();
      }
      return;
    }

    if (result == 'needs_permission') {
      setState(() {
        _downloading = false;
        _statusNote =
            'Разрешите установку из Meowdoku в открывшихся настройках, затем снова нажмите «Обновить».';
      });
      return;
    }

    // Gentle fallback if native install couldn't run.
    setState(() {
      _downloading = false;
      _statusNote = 'Не удалось установить напрямую — открываю ссылку…';
    });
    final opened = await AppUpdateService.openDownload(
      widget.release.downloadUrl,
    );
    if (!mounted) return;
    if (opened && !widget.release.forceUpdate) {
      Navigator.of(context).pop();
    } else if (!opened) {
      setState(() {
        _statusNote = 'Проверьте интернет и попробуйте снова.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final progress = _total > 0 ? (_received / _total).clamp(0.0, 1.0) : null;

    return PopScope(
      canPop: !_downloading && !widget.release.forceUpdate,
      child: Dialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedPetHead(
                skin: widget.skin,
                size: 96,
                seed: 5,
                enablePoke: true,
                happyOnMount: true,
              ),
              const SizedBox(height: 8),
              Text(
                'Доступно обновление!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'v${AppVersion.name} → v${widget.release.versionName}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: cs.primary,
                  ),
                ),
              ),
              if (widget.release.changelog.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 150),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      widget.release.changelog,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.38,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
              if (_downloading || _statusNote != null) ...<Widget>[
                const SizedBox(height: 12),
                if (_downloading)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: cs.primary,
                      backgroundColor: cs.primary.withValues(alpha: 0.16),
                    ),
                  ),
                if (_statusNote != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    _statusNote!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _downloading ? null : _startUpdate,
                  icon: Icon(
                    _downloading
                        ? Icons.downloading_rounded
                        : Icons.download_rounded,
                    size: 19,
                  ),
                  label: Text(
                    _downloading ? 'Загрузка…' : 'Обновить сейчас',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (!_downloading && !widget.release.forceUpdate) ...<Widget>[
                const SizedBox(height: 2),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Позже',
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
