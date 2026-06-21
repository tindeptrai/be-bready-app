import 'package:hive_flutter/hive_flutter.dart';
import '../../data/repositories/dictionary_repository.dart';

/// Lấy phiên âm IPA cho từ tiếng Anh từ Free Dictionary API.
/// Cache 2 tầng: memory (phiên hiện tại) + Hive (giữ giữa các lần mở app,
/// dùng được offline sau lần tra đầu).
class PhoneticService {
  PhoneticService._();
  static final PhoneticService instance = PhoneticService._();

  final _dict = DictionaryRepository();
  final Map<String, String?> _mem = {};

  Future<String?> ipa(String word) async {
    final w = word.trim().toLowerCase();
    if (w.isEmpty) return null;
    if (_mem.containsKey(w)) return _mem[w];

    final box = Hive.box('settings');
    final cached = box.get('ipa_$w');
    if (cached is String) {
      _mem[w] = cached;
      return cached;
    }

    try {
      final entry = await _dict.lookup(w);
      final p = (entry.phonetic != null && entry.phonetic!.isNotEmpty)
          ? entry.phonetic
          : null;
      _mem[w] = p;
      if (p != null) box.put('ipa_$w', p);
      return p;
    } catch (_) {
      _mem[w] = null; // không tìm thấy / lỗi mạng → khỏi gọi lại trong phiên
      return null;
    }
  }
}
