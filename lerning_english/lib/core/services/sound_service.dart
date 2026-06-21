import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Phát âm thanh "tick" ngắn mỗi khi bấm nút.
///
/// Tôn trọng cài đặt `soundEnabled` trong Hive box 'settings'.
/// Dùng player chế độ low-latency để bấm liên tục không bị trễ.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final AudioPlayer _player = AudioPlayer()
    ..setPlayerMode(PlayerMode.lowLatency)
    ..setReleaseMode(ReleaseMode.stop);

  static final AssetSource _tick = AssetSource('sfx/tick.wav');
  bool _primed = false;

  bool get _enabled {
    if (!Hive.isBoxOpen('settings')) return true;
    return Hive.box('settings').get('soundEnabled', defaultValue: true) as bool;
  }

  /// Bọc một callback để phát tick trước khi chạy. Tiện cho nút custom:
  /// `onTap: SoundService.instance.tap(onTap)`.
  VoidCallback? tap(VoidCallback? cb) {
    if (cb == null) return null;
    return () {
      tick();
      cb();
    };
  }

  /// Tiếng tick khi bấm nút.
  Future<void> tick() async {
    if (!_enabled) return;
    try {
      if (!_primed) {
        await _player.setSource(_tick); // nạp sẵn lần đầu cho nhanh
        _primed = true;
      }
      await _player.seek(Duration.zero);
      await _player.resume();
    } catch (_) {
      // Lỗi audio không được làm vỡ thao tác bấm nút.
    }
  }
}
