import 'package:hive_flutter/hive_flutter.dart';
import '../models/review_event.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

/// Queue offline + flush lên API.
class ReviewApiRepository {
  final _dio = ApiClient().dio;

  Box<ReviewEvent> get _queue => Hive.box<ReviewEvent>('review_queue');

  Future<void> queueAndFlush(ReviewEvent event) async {
    await _queue.add(event);
    await flush();
  }

  Future<void> flush() async {
    final events = _queue.values.toList();
    if (events.isEmpty) return;

    try {
      final payload = events.map((e) => {
        'clientEventId': e.clientEventId,
        'cardId': e.cardId,
        'known': e.known,
        'practiceMode': e.practiceMode,
        'answeredAt': e.answeredAt.toIso8601String(),
      }).toList();

      await _dio.post(ApiEndpoints.reviews, data: {'events': payload});

      // Xóa queue sau khi flush thành công
      await _queue.deleteAll(events.map((e) => e.key).toList());
    } catch (_) {
      // Offline → giữ nguyên queue
    }
  }
}
