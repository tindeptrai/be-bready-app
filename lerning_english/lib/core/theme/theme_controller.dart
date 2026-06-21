import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app_theme.dart';

/// Màu chủ đạo (accent) người dùng chọn: vàng (mặc định) hoặc tím.
final accentProvider =
    StateNotifierProvider<AccentNotifier, AppAccent>((ref) => AccentNotifier());

class AccentNotifier extends StateNotifier<AppAccent> {
  AccentNotifier() : super(_load()) {
    kCurrentAccent = state; // đồng bộ global cho gradient/shadow
  }

  static AppAccent _load() {
    final v = Hive.box('settings').get('accent', defaultValue: 'yellow') as String;
    return v == 'purple' ? AppAccent.purple : AppAccent.yellow;
  }

  Future<void> setAccent(AppAccent a) async {
    state = a;
    kCurrentAccent = a;
    await Hive.box('settings')
        .put('accent', a == AppAccent.purple ? 'purple' : 'yellow');
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(_load());

  static ThemeMode _load() {
    final box = Hive.box('settings');
    final val = box.get('themeMode', defaultValue: 'dark') as String;
    return val == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await Hive.box('settings')
        .put('themeMode', mode == ThemeMode.light ? 'light' : 'dark');
  }

  bool get isDark => state == ThemeMode.dark;
}
