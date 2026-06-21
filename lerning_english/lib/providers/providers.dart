import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/services/sync_service.dart';
import '../data/models/course.dart';
import '../data/models/deck.dart';
import '../data/models/flashcard.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/course_repository.dart';
import '../data/repositories/deck_repository.dart';
import '../data/repositories/flashcard_repository.dart' show FlashcardRepository, DeckProgress;
import '../data/repositories/review_api_repository.dart';
import '../data/repositories/stats_repository.dart';

// ── Singletons ──────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());
final courseRepositoryProvider = Provider<CourseRepository>((ref) => CourseRepository());
final deckRepositoryProvider = Provider<DeckRepository>((ref) => DeckRepository());
final flashcardRepositoryProvider = Provider<FlashcardRepository>((ref) => FlashcardRepository());
final statsRepositoryProvider = Provider<StatsRepository>((ref) => StatsRepository());
final reviewApiRepositoryProvider = Provider<ReviewApiRepository>((ref) => ReviewApiRepository());
final syncServiceProvider = Provider<SyncService>((ref) => SyncService(ref.read(reviewApiRepositoryProvider)));

final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

// ── Data providers ───────────────────────────────────────────────────────────

final coursesProvider = FutureProvider<List<Course>>((ref) {
  return ref.read(courseRepositoryProvider).getAll();
});

final decksProvider = FutureProvider<List<Deck>>((ref) {
  return ref.read(deckRepositoryProvider).getAll();
});

final decksForCourseProvider = FutureProvider.family<List<Deck>, String>((ref, courseId) {
  return ref.read(deckRepositoryProvider).getByCourse(courseId);
});

final cardsForDeckProvider = FutureProvider.family<List<Flashcard>, String>((ref, deckId) {
  return ref.read(flashcardRepositoryProvider).getByDeck(deckId);
});

final deckProgressProvider = FutureProvider.family<DeckProgress, String>((ref, deckId) async {
  final cards = await ref.watch(cardsForDeckProvider(deckId).future);
  return ref.read(flashcardRepositoryProvider).getProgress(cards);
});

final statsProvider = FutureProvider.autoDispose<StatsData>((ref) {
  return ref.read(statsRepositoryProvider).fetchStats();
});

/// Dữ liệu biểu đồ tuần hiện tại từ heatmap API.
/// weekdayCounts: {0=T2 … 6=CN} → số từ học trong ngày đó
final weeklyStatsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final now = DateTime.now();
  final monday = now.subtract(Duration(days: now.weekday - 1));

  // Week có thể span 2 tháng → fetch tất cả tháng cần thiết
  final Set<String> monthKeys = {};
  for (int i = 0; i < 7; i++) {
    final d = monday.add(Duration(days: i));
    monthKeys.add('${d.year}-${d.month}');
  }

  final Map<String, int> allCounts = {};
  for (final key in monthKeys) {
    final parts = key.split('-');
    final resp = await ApiClient().dio.get(
      ApiEndpoints.statsHeatmap(int.parse(parts[0]), int.parse(parts[1])),
    );
    final raw = resp.data['heatmap'] as Map<String, dynamic>? ?? {};
    raw.forEach((k, v) => allCounts[k] = (v as num).toInt());
  }

  final weekdayCounts = <int, int>{};
  for (int i = 0; i < 7; i++) {
    final d = monday.add(Duration(days: i));
    final dateKey =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    weekdayCounts[i] = allCounts[dateKey] ?? 0;
  }

  return {
    'weekdayCounts': weekdayCounts,
    'todayWd': now.weekday - 1, // 0=T2 … 6=CN
  };
});

// autoDispose: tự hủy khi không có widget nào watch → re-fetch mỗi lần vào tab
final notebookProvider = FutureProvider.autoDispose<List<Flashcard>>((ref) async {
  final resp = await ApiClient().dio.get(ApiEndpoints.notebook);
  return (resp.data as List).map((j) => Flashcard.fromJson(j as Map<String, dynamic>)).toList();
});

/// Settings: local-first từ Hive.
final settingsProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final box = Hive.box('settings');
  late StreamController<Map<String, dynamic>> ctrl;
  Map<String, dynamic> getValue() => {
        'companion': box.get('companion', defaultValue: 'happy') as String,
        'cardsPerDay': box.get('cardsPerDay', defaultValue: 20) as int,
      };
  void listener() => ctrl.add(getValue());
  ctrl = StreamController<Map<String, dynamic>>(
    onListen: () {
      box.listenable().addListener(listener);
      ctrl.add(getValue());
    },
    onCancel: () => box.listenable().removeListener(listener),
    sync: true,
  );
  return ctrl.stream;
});
