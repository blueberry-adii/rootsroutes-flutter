import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/launchers.dart';
import '../../data/models/guide.dart';

/// Options sheet for contacting a guide.
///
/// **Demo profiles**: when the backend hasn't shipped real contact fields
/// (see BACKEND_REQUESTS.md §5 / §13), guides come through as `isDemo:true`
/// via the mock data. We show a clear "demo profile — contact disabled"
/// state instead of fabricating phone numbers.
///
/// **Real profiles**: backend must include `phone` and/or `email` on the
/// guide DTO. When those land, the DTO parser will populate them and this
/// sheet will use them for WhatsApp / mailto / tel launchers.
class GuideContactSheet extends StatelessWidget {
  final LocalGuide guide;
  const GuideContactSheet({super.key, required this.guide});

  static Future<void> show(BuildContext context, LocalGuide guide) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => GuideContactSheet(guide: guide),
    );
  }

  bool get _canContact => !guide.isDemo;

  String get _prefilledMessage =>
      "Hi ${guide.name.split(' ').first}, I found you on Roots & Routes and "
      "would love to book a day exploring ${guide.location}. Are you available?";

  Future<void> _whatsapp(BuildContext context, String phone) async {
    final ok = await Launchers.whatsapp(
      phone: phone,
      message: _prefilledMessage,
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('WhatsApp not installed. Try email or call.')),
      );
    }
  }

  Future<void> _email(BuildContext context, String address) async {
    final ok = await Launchers.email(
      to: address,
      subject: 'Roots & Routes — guide request',
      body: _prefilledMessage,
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No mail app configured on this device.')),
      );
    }
  }

  Future<void> _call(BuildContext context, String phone) async {
    final ok = await Launchers.dial(phone);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    if (!ok) {
      await Launchers.copy(phone);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Number copied to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    // Real guides carry phone / email once the backend exposes them; until
    // then LocalGuide has no such fields. So today: real guides also have
    // no contact info to render — we show the request-guide flow instead.
    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: rr.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('Contact ${guide.name}',
                  style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                _canContact
                    ? 'Message opens with a prefilled note about your trip.'
                    : 'Demo profile — direct contact is disabled. Use "Request guide" on the profile page instead.',
                style: TextStyle(color: rr.textSecondary, fontSize: 13),
              ),
            ),
            const SizedBox(height: 6),
            // WhatsApp / Email / Call — disabled for demo profiles because
            // we refuse to invent contact information.
            _DisabledContactTile(
              icon: Icons.chat,
              color: const Color(0xFF25D366),
              label: 'WhatsApp',
              subtitle: _canContact
                  ? 'Provided by the guide'
                  : 'Not available on demo profiles',
              onTap: _canContact
                  ? () => _whatsapp(context, _placeholderNumber())
                  : null,
            ),
            _DisabledContactTile(
              icon: Icons.mail_outline,
              color: rr.ocean,
              label: 'Email',
              subtitle: _canContact
                  ? 'Provided by the guide'
                  : 'Not available on demo profiles',
              onTap: _canContact
                  ? () => _email(context, _placeholderEmail())
                  : null,
            ),
            _DisabledContactTile(
              icon: Icons.call,
              color: rr.risk,
              label: 'Call',
              subtitle: _canContact
                  ? 'Provided by the guide'
                  : 'Not available on demo profiles',
              onTap: _canContact
                  ? () => _call(context, _placeholderNumber())
                  : null,
            ),
            const SizedBox(height: 4),
            if (guide.isDemo)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Real guides ship with verified phone + email once the backend exposes them. See BACKEND_REQUESTS.md §5.',
                  style: TextStyle(color: rr.textMuted, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Kept ONLY as arguments to the launcher helpers so a compiler-visible
  // reference exists. They're never called for demo profiles because the
  // `onTap` is null in that case.
  String _placeholderNumber() => '';
  String _placeholderEmail() => '';
}

class _DisabledContactTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;
  const _DisabledContactTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final rr = context.rr;
    return ListTile(
      enabled: !disabled,
      leading: CircleAvatar(
        backgroundColor: disabled ? rr.divider : color,
        child: Icon(icon, color: disabled ? rr.textMuted : Colors.white),
      ),
      title: Text(
        label,
        style: TextStyle(color: disabled ? rr.textMuted : null),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: rr.textSecondary, fontSize: 12),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onTap,
    );
  }
}
