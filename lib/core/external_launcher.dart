import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ExternalLauncher {
  static const _channel = MethodChannel('com.ahsan.spaceshare/launcher');

  // convert local pakistani numbers like 03xx... into 923xx... for whatsapp
  static String normalizePhoneForWhatsApp(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = '92${digits.substring(1)}';
    }
    return digits;
  }

  // open whatsapp chat directly on android, or fall back to wa.me link
  static Future<void> openWhatsApp(
    BuildContext context,
    String phone, {
    String? message,
  }) async {
    final normalized = normalizePhoneForWhatsApp(phone);
    if (normalized.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No valid contact number provided.')),
        );
      }
      return;
    }
    final textParam = message != null && message.isNotEmpty
        ? '&text=${Uri.encodeComponent(message)}'
        : '';
    final appUri = 'whatsapp://send?phone=$normalized$textParam';
    final webUri = 'https://wa.me/$normalized'
        '${message != null && message.isNotEmpty ? '?text=${Uri.encodeComponent(message)}' : ''}';

    if (!kIsWeb) {
      try {
        await _channel.invokeMethod('openUrl', {'url': appUri});
        return;
      } catch (_) {
        // Fallback to wa.me if WhatsApp app scheme isn't available.
      }
    }
    if (!context.mounted) return;
    await _launch(context, webUri, fallbackCopy: phone);
  }

  // launch external google maps app at the pinned coordinates
  static Future<void> openGoogleMaps(
    BuildContext context,
    double lat,
    double lng,
  ) async {
    final url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    await _launch(context, url, fallbackCopy: '$lat, $lng');
  }

  static Future<void> _launch(
    BuildContext context,
    String url, {
    required String fallbackCopy,
  }) async {
    if (!kIsWeb) {
      try {
        await _channel.invokeMethod('openUrl', {'url': url});
        return;
      } catch (_) {}
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Copied link ($fallbackCopy) to clipboard.')),
      );
    }
  }
}
