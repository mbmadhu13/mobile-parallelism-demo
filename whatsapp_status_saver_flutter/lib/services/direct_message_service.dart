import 'package:url_launcher/url_launcher.dart';

/// Provides a simple API to open a WhatsApp chat without saving
/// the number to contacts.
///
/// It uses the official "wa.me" URI scheme:
///   https://wa.me/<phone>?text=<encoded-text>
class DirectMessageService {
  Future<void> openChat({
    required String phoneWithCountryCode,
    String? message,
  }) async {
    final normalizedPhone =
        phoneWithCountryCode.replaceAll(' ', '').replaceAll('+', '');

    final buffer = StringBuffer('https://wa.me/$normalizedPhone');
    if (message != null && message.trim().isNotEmpty) {
      final encoded = Uri.encodeComponent(message.trim());
      buffer.write('?text=$encoded');
    }

    final uri = Uri.parse(buffer.toString());

    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      throw Exception('Could not launch WhatsApp');
    }
  }
}