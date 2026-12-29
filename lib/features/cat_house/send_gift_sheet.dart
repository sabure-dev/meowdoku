import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';
import 'cat_house_social_service.dart';

/// Cozy dialog to mail a wrapped watercolor gift parcel to a friend's room.
class SendGiftSheet extends StatelessWidget {
  const SendGiftSheet({
    super.key,
    required this.settings,
    required this.friendId,
    required this.friendName,
  });

  final AppSettingsController settings;
  final String friendId;
  final String friendName;

  static Future<bool?> show(
    BuildContext context, {
    required AppSettingsController settings,
    required String friendId,
    required String friendName,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SendGiftSheet(
        settings: settings,
        friendId: friendId,
        friendName: friendName,
      ),
    );
  }

  Future<void> _send(
    BuildContext context, {
    required String kind,
    required int cost,
    required int reward,
    required String msg,
  }) async {
    if (settings.paws < cost) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Недостаточно лапок для посылки!')),
        );
      return;
    }
    final ok = await CatHouseSocialService.sendGiftParcel(
      recipientId: friendId,
      senderName: settings.profileName,
      giftKind: kind,
      pawsAmount: reward,
      message: msg,
    );
    if (ok) {
      await settings.spendPaws(cost);
    }
    if (context.mounted) Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    final theme = settings.activeTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Image.asset('assets/icons/furn_gift_parcel.png', width: 68),
            const SizedBox(height: 8),
            Text(
              'Посылка для $friendName',
              style: TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Появится прямо на полу в домике у друга!',
              style: TextStyle(fontSize: 12.5, color: theme.textSecondary),
            ),
            const SizedBox(height: 14),
            _GiftTile(
              title: 'Коробочка печенья',
              subtitle: 'Друг получит +15 🐾 (стоит 10 🐾)',
              icon: Icons.cookie_rounded,
              color: const Color(0xFFDE9537),
              onTap: () => _send(
                context,
                kind: 'cookie',
                cost: 10,
                reward: 15,
                msg: 'прислал(а) коробочку печенья 🍪',
              ),
            ),
            const SizedBox(height: 8),
            _GiftTile(
              title: 'Цветочек из оранжереи',
              subtitle: 'Друг получит +25 🐾 (стоит 15 🐾)',
              icon: Icons.local_florist_rounded,
              color: const Color(0xFFE07A9A),
              onTap: () => _send(
                context,
                kind: 'flower',
                cost: 15,
                reward: 25,
                msg: 'прислал(а) букетик из садика 🌸',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GiftTile extends StatelessWidget {
  const _GiftTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: color.withValues(alpha: 0.12),
      leading: CircleAvatar(
        backgroundColor: color,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.send_rounded, size: 19),
      onTap: onTap,
    );
  }
}
