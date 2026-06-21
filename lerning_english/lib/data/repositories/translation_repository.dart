import 'package:dio/dio.dart';

/// Dịch Anh↔Việt qua API miễn phí (không cần key).
/// Ưu tiên Google gtx (sạch cho từ đơn) → MyMemory dự phòng.
class TranslationRepository {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  /// Dịch [text] từ ngôn ngữ [from] sang [to] (mã 'en' | 'vi').
  Future<String> translate(String text, {required String from, required String to}) async {
    final q = text.trim();
    if (q.isEmpty) return '';
    try {
      return await _gtx(q, from, to);
    } catch (_) {
      return await _myMemory(q, from, to); // dự phòng
    }
  }

  Future<String> _gtx(String q, String from, String to) async {
    final resp = await _dio.get(
      'https://translate.googleapis.com/translate_a/single',
      queryParameters: {
        'client': 'gtx',
        'sl': from,
        'tl': to,
        'dt': 't',
        'q': q,
      },
    );
    // Cấu trúc: [[["dịch","gốc",...], ...], ...]
    final data = resp.data as List;
    final segments = data[0] as List;
    final buf = StringBuffer();
    for (final s in segments) {
      buf.write((s as List)[0] as String);
    }
    final out = buf.toString().trim();
    if (out.isEmpty) throw Exception('empty');
    return out;
  }

  Future<String> _myMemory(String q, String from, String to) async {
    final resp = await _dio.get(
      'https://api.mymemory.translated.net/get',
      queryParameters: {'q': q, 'langpair': '$from|$to'},
    );
    final m = resp.data as Map<String, dynamic>;
    final t = (m['responseData']?['translatedText'] as String?)?.trim() ?? '';
    // MyMemory hay thêm ';' cuối — bỏ đi.
    return t.replaceAll(RegExp(r'[;]+$'), '').trim();
  }
}
