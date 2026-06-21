import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  static const double normalRate = 0.5;
  static const double slowRate = 0.15; // chậm rõ rệt so với normal 0.5

  bool _inited = false;

  Future<void> _init() async {
    if (_inited) return;
    await _tts.setLanguage('en-US');
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _inited = true;
  }

  Future<void> speak(String text, {double rate = normalRate}) async {
    await _init();
    await _tts.stop();
    // setSpeechRate phải hoàn tất TRƯỚC khi speak để rate áp dụng cho câu này.
    await _tts.setSpeechRate(rate);
    await _tts.speak(text);
  }

  Future<void> speakSlow(String text) => speak(text, rate: slowRate);

  Future<void> stop() => _tts.stop();
}
