import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Nhắc ôn tập "Golden Time" kiểu MochiVocab bằng thông báo cục bộ.
///
/// Lên lịch một thông báo lặp lại mỗi ngày vào một giờ cố định nhắc người
/// dùng quay lại ôn những từ đến hạn.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tz.initializeTimeZones();
    // Bắt buộc set local timezone, nếu không tz.local mặc định là UTC
    // → đặt lịch "11:55" sẽ thành 11:55 UTC = 18:55 giờ VN.
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // Xin quyền (Android 13+ và iOS).
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    // Quyền đặt alarm chính xác (Android 12+) → noti nổ đúng giờ kể cả khi
    // app bị kill hoặc máy ở chế độ Doze.
    await androidImpl?.requestExactAlarmsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _ready = true;
  }

  /// Đặt lịch nhắc ôn hằng ngày vào [hour]:[minute] (mặc định 20:00).
  /// [name] để cá nhân hóa nội dung ("Tin ơi, …").
  Future<void> scheduleDailyReminder({
    int hour = 20,
    int minute = 0,
    String? name,
  }) async {
    await init();
    await cancelAll(); // tránh trùng lịch khi đổi giờ

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_review',
        'Nhắc ôn tập',
        channelDescription: 'Nhắc bạn ôn từ vựng vào Golden Time',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final who = (name != null && name.trim().isNotEmpty)
        ? '${name.trim().split(' ').last} ơi, đến'
        : 'Đến';
    await _plugin.zonedSchedule(
      1001,
      '🔥 $who giờ ôn từ vựng!',
      'Có từ đang chờ bạn ôn lại. Học 5 phút để giữ streak nhé!',
      _nextInstanceOf(hour, minute),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // lặp lại mỗi ngày
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
