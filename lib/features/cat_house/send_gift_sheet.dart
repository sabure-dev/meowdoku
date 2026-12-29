import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';
import 'cat_house_social_service.dart';

/// Cozy dialog to mail a **real custom letter** and/or a wrapped watercolor
/// gift parcel to a friend's **Кото-дом**.
class SendGiftSheet extends StatefulWidget {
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
      isScrollControlled: true,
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

  @override
  State<SendGiftSheet> createState() => _SendGiftSheetState();
}

class _SendGiftSheetState extends State<SendGiftSheet> {
  final TextEditingController _letterCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _letterCtrl.dispose();
    super.dispose();
  }

  Future<void> _send({
    required String kind,
    required int cost,
    required int reward,
    required String fallbackMsg,
  }) async {
    if (_sending) return;
    if (widget.settings.paws < cost) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Недостаточно лапок для посылки!')),
        );
      return;
    }
    final customText = _letterCtrl.text.trim();
    final message = customText.isNotEmpty ? customText : fallbackMsg;
    setState(() => _sending = true);
    final ok = await CatHouseSocialService.sendGiftParcel(
      recipientId: widget.friendId,
      senderName: widget.settings.profileName,
      giftKind: kind,
      pawsAmount: reward,
      message: message,
    );
    if (ok) {
      if (cost > 0) await widget.settings.spendPaws(cost);
      await CatHouseSocialService.signGuestbook(
        ownerId: widget.friendId,
        visitorName: widget.settings.profileName,
        visitorSkinId: widget.settings.profileAvatarSkinId,
        message: kind == 'letter'
            ? 'прислал(а) письмо: «$message»'
            : 'прислал(а) посылку: «$message»',
      );
    }
    if (mounted) Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Image.asset('assets/icons/furn_gift_parcel.png', width: 62),
              const SizedBox(height: 8),
              Text(
                'Письмо или посылка: ${widget.friendName}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _letterCtrl,
                maxLines: 3,
                maxLength: 160,
                decoration: InputDecoration(
                  hintText: 'Напишите тёплое письмо другу…',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4FA29A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _sending
                      ? null
                      : () {
                          if (_letterCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Напишите пару слов для письма!'),
                                ),
                              );
                            return;
                          }
                          _send(
                            kind: 'letter',
                            cost: 0,
                            reward: 5,
                            fallbackMsg: 'Передаю привет!',
                          );
                        },
                  icon: const Icon(Icons.mail_rounded, size: 18),
                  label: const Text(
                    'Отправить письмо (бесплатно • другу +5 🐾)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _GiftTile(
                title: 'Коробочка печенья + письмо',
                subtitle: 'Друг получит +15 🐾 (стоит 10 🐾)',
                icon: Icons.cookie_rounded,
                color: const Color(0xFFDE9537),
                onTap: () => _send(
                  kind: 'cookie',
                  cost: 10,
                  reward: 15,
                  fallbackMsg: 'прислал(а) коробочку печенья 🍪',
                ),
              ),
              const SizedBox(height: 8),
              _GiftTile(
                title: 'Цветочек из садика + письмо',
                subtitle: 'Друг получит +25 🐾 (стоит 15 🐾)',
                icon: Icons.local_florist_rounded,
                color: const Color(0xFFE07A9A),
                onTap: () => _send(
                  kind: 'flower',
                  cost: 15,
                  reward: 25,
                  fallbackMsg: 'прислал(а) букетик из садика 🌸',
                ),
              ),
            ],
          ),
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
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
      trailing: const Icon(Icons.send_rounded, size: 18),
      onTap: onTap,
    );
  }
}
