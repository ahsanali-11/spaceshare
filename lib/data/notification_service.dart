import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (kIsWeb || _initialized) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _initialized = true;
    } catch (_) {
      // Non-fatal: notifications are optional on devices without permissions.
    }
  }

  static Future<void> showBookingAlert(String title, String body) async {
    if (kIsWeb || !_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'spaceshare_bookings',
          'Booking Updates',
          channelDescription: 'Alerts for SpaceShare booking requests and updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
      );
    } catch (_) {}
  }
}
