import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ShareService {
  /// Share text using the system share sheet.
  Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject ?? 'Voice Note'));
  }

  /// Open WhatsApp with pre-filled message. Phone is optional.
  Future<void> shareToWhatsApp(String text, {String? phone}) async {
    final encoded = Uri.encodeComponent(text);
    final uri = phone != null && phone.isNotEmpty
        ? Uri.parse('https://wa.me/$phone?text=$encoded')
        : Uri.parse('https://wa.me/?text=$encoded');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback: system share
      await shareText(text);
    }
  }

  /// Open email client with pre-filled recipient and body.
  Future<void> shareToEmail(String text, {String? recipient, String? subject}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: recipient ?? '',
      queryParameters: {
        'subject': subject ?? 'Voice Note',
        'body': text,
      },
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      await shareText(text);
    }
  }

  /// Copy text to clipboard.
  Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }
}
