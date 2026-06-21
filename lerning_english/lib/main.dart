import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/services/sync_service.dart';
import 'data/models/review_event.dart';
import 'data/repositories/review_api_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Chỉ còn 2 box: review_queue (offline) + settings (local prefs)
  Hive.registerAdapter(ReviewEventAdapter());
  await Hive.openBox<ReviewEvent>('review_queue');
  await Hive.openBox('settings');

  final syncService = SyncService(ReviewApiRepository());
  syncService.sync();

  Connectivity().onConnectivityChanged.listen((results) {
    final hasNet = results.any((r) => r != ConnectivityResult.none);
    if (hasNet) syncService.sync();
  });

  // Chỉ đặt lịch nhắc khi user bật, và dùng đúng giờ đã lưu.
  try {
    final box = Hive.box('settings');
    final notifEnabled = box.get('notifEnabled', defaultValue: true) as bool;
    if (notifEnabled) {
      final hour = box.get('reminderHour', defaultValue: 20) as int;
      final name = box.get('userName', defaultValue: '') as String;
      await NotificationService.instance
          .scheduleDailyReminder(hour: hour, name: name);
    } else {
      await NotificationService.instance.cancelAll();
    }
  } catch (_) {}

  runApp(const ProviderScope(child: App()));
}
