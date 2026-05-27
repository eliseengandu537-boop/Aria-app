import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens WhatsApp with a phone number and pre-filled message.
///
/// IMPORTANT: WhatsApp does NOT allow third-party apps to auto-send messages.
/// This helper only opens the WhatsApp chat with the message ready in the
/// composer — the user still has to press the green send button themselves.
/// Trying to auto-tap send via accessibility services violates WhatsApp's
/// terms of service and Google Play policy and will get apps banned.
class WhatsAppLauncher {
  WhatsAppLauncher._();

  /// Opens WhatsApp to [phone] with [message] pre-filled.
  ///
  /// [phone] should be in international format with no '+' or spaces:
  /// e.g. for +27 82 123 4567 use "27821234567".
  static Future<bool> open({
    required String phone,
    required String message,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final encodedMsg = Uri.encodeComponent(message);
    final urls = [
      // Native WhatsApp deep link (preferred on Android).
      Uri.parse('whatsapp://send?phone=$cleanPhone&text=$encodedMsg'),
      // Fallback web link (opens browser → redirects to WhatsApp).
      Uri.parse('https://wa.me/$cleanPhone?text=$encodedMsg'),
    ];
    for (final url in urls) {
      try {
        if (await canLaunchUrl(url)) {
          return await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        debugPrint('WhatsApp launch attempt failed for $url: $e');
      }
    }
    return false;
  }
}
