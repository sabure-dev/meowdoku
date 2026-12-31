import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../core/auth/account_service.dart';
import 'app_settings_controller.dart';

/// Cozy modal sheet for linking a single permanent account across
/// Android APK, iPhone PWA, and Web (keeping the exact same friend code,
/// friends list, leaderboard row, and Cat House).
class AccountSheet extends StatefulWidget {
  const AccountSheet({
    super.key,
    required this.settings,
    this.onOpenTransferCode,
  });

  final AppSettingsController settings;
  final VoidCallback? onOpenTransferCode;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings, {
    VoidCallback? onOpenTransferCode,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AccountSheet(
        settings: settings,
        onOpenTransferCode: onOpenTransferCode,
      ),
    );
  }

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final TextEditingController _loginCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  int _mode = 0; // 0 = link current account, 1 = sign into existing
  bool _obscure = true;
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final login = _loginCtrl.text.trim();
    final password = _passCtrl.text;
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    final res = _mode == 0
        ? await widget.settings.linkAccount(
            loginOrEmail: login,
            password: password,
          )
        : await widget.settings.signInAccount(
            loginOrEmail: login,
            password: password,
          );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = res.message;
      _isError = !res.ok;
      if (res.emailExists) _mode = 1;
    });
    if (res.ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(res.message)));
      Navigator.of(context).pop();
    }
  }

  Future<void> _syncNow() async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    final ok = await widget.settings.syncWithCloud();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isError = !ok;
      _message = ok
          ? 'Прогресс и Кото-дом синхронизированы ☁️'
          : 'Не удалось синхронизировать. Проверь интернет.';
    });
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    await widget.settings.signOutAccount();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = 'Вы вышли из аккаунта. На этом устройстве будет локальный профиль.';
      _isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final snap = AccountService.current();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9CDBD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Icon(
                  snap.isLinked
                      ? Icons.verified_user_rounded
                      : Icons.person_outline_rounded,
                  color: snap.isLinked ? const Color(0xFF4C9A6A) : theme.accent,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Единый аккаунт',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Один ID, список друзей, таблица лидеров и Кото-дом на Android, iPhone и в браузере.',
              style: TextStyle(
                fontSize: 13,
                color: theme.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            if (!snap.isAvailable)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Сервер Supabase сейчас недоступен — игра сохраняется локально.',
                  style: TextStyle(fontSize: 13, color: theme.textPrimary),
                ),
              )
            else if (snap.isLinked) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF4C9A6A).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF4C9A6A),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            snap.displayLogin ?? 'Подключён',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            'Синхронизация активна',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _syncNow,
                icon: const Icon(Icons.cloud_sync_rounded),
                label: const Text('Синхронизировать сейчас'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Выйти из аккаунта'),
              ),
            ] else ...<Widget>[
              SegmentedButton<int>(
                segments: const <ButtonSegment<int>>[
                  ButtonSegment<int>(
                    value: 0,
                    label: Text('Сохранить этот'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text('Войти в свой'),
                  ),
                ],
                selected: <int>{_mode},
                onSelectionChanged: (s) {
                  setState(() {
                    _mode = s.first;
                    _message = null;
                    _isError = false;
                  });
                },
              ),
              const SizedBox(height: 12),
              Text(
                _mode == 0
                    ? 'Придумай логин (или укажи email) и пароль — твой текущий код друга, друзья и прогресс останутся.'
                    : 'Введи логин и пароль с другого устройства — откроется тот же самый аккаунт без дубля в лидерах.',
                style: TextStyle(fontSize: 12.5, color: theme.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _loginCtrl,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Логин или email',
                  hintText: 'например: sabure',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (!_busy) _submit();
                },
                decoration: InputDecoration(
                  labelText: 'Пароль (от 6 символов)',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _mode == 0 ? 'Привязать аккаунт' : 'Войти в аккаунт',
                      ),
              ),
            ],
            if (_message != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isError
                      ? AppColors.danger.withValues(alpha: 0.1)
                      : const Color(0xFF4C9A6A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _message!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _isError ? AppColors.danger : theme.textPrimary,
                  ),
                ),
              ),
            ],
            if (widget.onOpenTransferCode != null) ...<Widget>[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onOpenTransferCode!();
                },
                icon: const Icon(Icons.sync_alt_rounded, size: 18),
                label: const Text('Резервный код без интернета (MEOW1)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
