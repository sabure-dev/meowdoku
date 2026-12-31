import 'package:supabase_flutter/supabase_flutter.dart';

/// Snapshot of the current Supabase account identity.
class AccountSnapshot {
  const AccountSnapshot({
    required this.isAvailable,
    required this.isLinked,
    this.userId,
    this.displayLogin,
  });

  final bool isAvailable;
  final bool isLinked;
  final String? userId;
  final String? displayLogin;

  static const AccountSnapshot unavailable = AccountSnapshot(
    isAvailable: false,
    isLinked: false,
  );
}

/// Result of a link / sign-in / sign-out attempt.
class AccountResult {
  const AccountResult({
    required this.ok,
    required this.message,
    this.needsEmailConfirm = false,
    this.emailExists = false,
  });

  final bool ok;
  final String message;
  final bool needsEmailConfirm;
  final bool emailExists;
}

/// Cross-device Supabase identity manager.
///
/// Converts an anonymous session in-place via `updateUser()` so the player
/// keeps the EXACT same `auth.uid()`, `friend_code`, friends list, guestbook,
/// leaderboard entry, and Cat House across Android APK, iPhone PWA, and Web.
class AccountService {
  const AccountService._();

  static const String _syntheticDomain = 'meowdoku.app';
  static final RegExp _loginRe = RegExp(r'^[a-z0-9._-]{3,32}$');

  static SupabaseClient? get _clientOrNull {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static AccountSnapshot current() {
    final client = _clientOrNull;
    if (client == null) return AccountSnapshot.unavailable;
    final user = client.auth.currentUser;
    if (user == null) {
      return const AccountSnapshot(isAvailable: true, isLinked: false);
    }
    final linked = !user.isAnonymous && (user.email?.isNotEmpty ?? false);
    return AccountSnapshot(
      isAvailable: true,
      isLinked: linked,
      userId: user.id,
      displayLogin: linked ? formatDisplayLogin(user.email!) : null,
    );
  }

  /// Strips our synthetic domain so simple logins show cleanly (`sabure`).
  static String formatDisplayLogin(String email) {
    const suffix = '@$_syntheticDomain';
    if (email.toLowerCase().endsWith(suffix)) {
      return email.substring(0, email.length - suffix.length);
    }
    return email;
  }

  /// Accepts either a real email (`name@example.com`) or a simple login
  /// (`sabure` → `sabure@meowdoku.app`). Returns `null` if invalid.
  static String? resolveEmail(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('@')) {
      final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
      return emailOk ? trimmed : null;
    }
    if (!_loginRe.hasMatch(trimmed)) return null;
    return '$trimmed@$_syntheticDomain';
  }

  static String _friendlyAuthError(AuthException e) {
    final code = (e.code ?? '').toLowerCase();
    final msg = e.message.toLowerCase();
    if (code == 'email_exists' ||
        code == 'user_already_exists' ||
        msg.contains('already been registered') ||
        msg.contains('already exists')) {
      return 'Этот логин или email уже занят — попробуй вкладку «Войти».';
    }
    if (code == 'invalid_credentials' || msg.contains('invalid login')) {
      return 'Неверный логин/email или пароль.';
    }
    if (code == 'weak_password' || msg.contains('at least')) {
      return 'Пароль слишком короткий (нужно минимум 6 символов).';
    }
    if (code == 'over_email_send_rate_limit' || code == 'over_request_rate_limit') {
      return 'Слишком много попыток. Подожди минуту и попробуй снова.';
    }
    if (code == 'email_address_invalid' || msg.contains('invalid email')) {
      return 'Некорректный логин или email.';
    }
    if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
      return 'Почта ещё не подтверждена. Открой письмо со ссылкой или отключи Confirm email в Supabase.';
    }
    return 'Ошибка входа: ${e.message}';
  }

  /// Converts the current anonymous account into a permanent login/password
  /// account in-place (preserving `auth.uid()`, friend code, friends & score).
  static Future<AccountResult> linkCurrentUser({
    required String loginOrEmail,
    required String password,
  }) async {
    final client = _clientOrNull;
    if (client == null) {
      return const AccountResult(
        ok: false,
        message: 'Сервер сейчас недоступен.',
      );
    }
    final isRealEmail = loginOrEmail.trim().contains('@');
    final email = resolveEmail(loginOrEmail);
    if (email == null) {
      return const AccountResult(
        ok: false,
        message:
            'Укажи email или логин (3–32 символа: латиница, цифры, . _ -).',
      );
    }
    if (password.length < 6) {
      return const AccountResult(
        ok: false,
        message: 'Пароль должен быть не короче 6 символов.',
      );
    }

    try {
      var user = client.auth.currentUser;
      if (user == null) {
        final res = await client.auth.signInAnonymously();
        user = res.user;
      }
      if (user == null) {
        return const AccountResult(
          ok: false,
          message: 'Не удалось подготовить сессию. Попробуй ещё раз.',
        );
      }
      if (!user.isAnonymous && (user.email?.isNotEmpty ?? false)) {
        return AccountResult(
          ok: false,
          message:
              'К этому устройству уже привязан аккаунт (${formatDisplayLogin(user.email!)}).',
        );
      }

      // Per Supabase docs: NEVER call signUp() when converting an anonymous
      // user (that creates a duplicate UID). Always use updateUser().
      final emailRes = await client.auth.updateUser(
        UserAttributes(email: email),
      );
      final updated = emailRes.user;
      final awaitingConfirm =
          updated == null ||
          (updated.newEmail?.isNotEmpty ?? false) ||
          (updated.email?.toLowerCase() != email);

      if (awaitingConfirm) {
        return AccountResult(
          ok: false,
          needsEmailConfirm: true,
          message: isRealEmail
              ? 'Отправили письмо для подтверждения на $email. Подтверди его, чтобы завершить привязку (или выключи Confirm email в Supabase).'
              : 'В Supabase сейчас включено подтверждение почты (Confirm email). Выключи его в Authentication → Providers → Email, чтобы работали короткие логины без писем.',
        );
      }

      await client.auth.updateUser(UserAttributes(password: password));
      await client.auth.refreshSession();

      return AccountResult(
        ok: true,
        message:
            'Аккаунт «${formatDisplayLogin(email)}» привязан! Твой ID, друзья и прогресс сохранены.',
      );
    } on AuthException catch (e) {
      final code = (e.code ?? '').toLowerCase();
      return AccountResult(
        ok: false,
        emailExists:
            code == 'email_exists' ||
            code == 'user_already_exists' ||
            e.message.toLowerCase().contains('already'),
        message: _friendlyAuthError(e),
      );
    } catch (_) {
      return const AccountResult(
        ok: false,
        message: 'Не удалось связаться с сервером. Проверь интернет.',
      );
    }
  }

  /// Signs into an existing permanent account so this device shares the exact
  /// same `auth.uid()`, friend code, friends list, leaderboard row & Cat House.
  static Future<AccountResult> signInExisting({
    required String loginOrEmail,
    required String password,
  }) async {
    final client = _clientOrNull;
    if (client == null) {
      return const AccountResult(
        ok: false,
        message: 'Сервер сейчас недоступен.',
      );
    }
    final email = resolveEmail(loginOrEmail);
    if (email == null) {
      return const AccountResult(
        ok: false,
        message: 'Укажи корректный логин или email.',
      );
    }
    if (password.length < 6) {
      return const AccountResult(
        ok: false,
        message: 'Пароль должен быть не короче 6 символов.',
      );
    }
    try {
      await client.auth.signInWithPassword(email: email, password: password);
      return AccountResult(
        ok: true,
        message: 'Вы вошли в «${formatDisplayLogin(email)}»!',
      );
    } on AuthException catch (e) {
      return AccountResult(ok: false, message: _friendlyAuthError(e));
    } catch (_) {
      return const AccountResult(
        ok: false,
        message: 'Не удалось войти. Проверь интернет.',
      );
    }
  }

  static Future<void> signOut() async {
    final client = _clientOrNull;
    if (client == null) return;
    await client.auth.signOut();
  }
}
