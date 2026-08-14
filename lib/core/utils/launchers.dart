import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Tiny wrappers around url_launcher for the actions the app initiates
/// (dial a number, WhatsApp a guide, email a guide, copy trip to clipboard).
class Launchers {
  Launchers._();

  /// Places a real phone call via the native dialer.
  static Future<bool> dial(String phone) async {
    final uri = Uri(scheme: 'tel', path: _clean(phone));
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri);
  }

  /// Opens WhatsApp with a prefilled message; falls back to `sms:` if not
  /// installed.
  static Future<bool> whatsapp({
    required String phone,
    required String message,
  }) async {
    final wa = Uri.parse(
        'https://wa.me/${_clean(phone)}?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(wa)) {
      return launchUrl(wa, mode: LaunchMode.externalApplication);
    }
    final sms = Uri(
      scheme: 'sms',
      path: _clean(phone),
      queryParameters: {'body': message},
    );
    if (await canLaunchUrl(sms)) return launchUrl(sms);
    return false;
  }

  /// Opens the mail app with a prefilled draft.
  static Future<bool> email({
    required String to,
    required String subject,
    required String body,
  }) async {
    final uri = Uri(
      scheme: 'mailto',
      path: to,
      queryParameters: {'subject': subject, 'body': body},
    );
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri);
  }

  /// Puts text on the system clipboard.
  static Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  /// Opens an arbitrary URL in the default browser.
  static Future<bool> openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static String _clean(String phone) =>
      phone.replaceAll(RegExp(r'[^\d+]'), '');
}
