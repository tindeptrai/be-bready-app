import 'package:dio/dio.dart';

/// Một nghĩa theo loại từ (noun/verb/...).
class DictMeaning {
  final String partOfSpeech;
  final List<DictDef> definitions;
  const DictMeaning({required this.partOfSpeech, required this.definitions});
}

class DictDef {
  final String definition;
  final String? example;
  const DictDef({required this.definition, this.example});
}

/// Kết quả tra cứu một từ.
class DictionaryEntry {
  final String word;
  final String? phonetic;
  final List<DictMeaning> meanings;
  const DictionaryEntry({
    required this.word,
    this.phonetic,
    required this.meanings,
  });
}

/// Ngoại lệ "không tìm thấy từ".
class WordNotFoundException implements Exception {}

/// Tra từ điển tiếng Anh qua Free Dictionary API (miễn phí, không cần key).
/// Dùng Dio riêng (không auth, không baseUrl localhost).
class DictionaryRepository {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  static const _base = 'https://api.dictionaryapi.dev/api/v2/entries/en';

  Future<DictionaryEntry> lookup(String word) async {
    final w = word.trim().toLowerCase();
    try {
      final resp = await _dio.get('$_base/${Uri.encodeComponent(w)}');
      final data = resp.data as List;
      if (data.isEmpty) throw WordNotFoundException();
      return _parse(w, data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) throw WordNotFoundException();
      rethrow; // lỗi mạng → để UI báo
    }
  }

  DictionaryEntry _parse(String word, List data) {
    String? phonetic;
    final meanings = <DictMeaning>[];

    for (final entry in data) {
      final e = entry as Map<String, dynamic>;
      phonetic ??= (e['phonetic'] as String?);
      // phonetic có thể nằm trong mảng phonetics
      if (phonetic == null || phonetic.isEmpty) {
        final phs = (e['phonetics'] as List?) ?? [];
        for (final p in phs) {
          final t = (p as Map)['text'] as String?;
          if (t != null && t.isNotEmpty) {
            phonetic = t;
            break;
          }
        }
      }
      for (final m in (e['meanings'] as List? ?? [])) {
        final mm = m as Map<String, dynamic>;
        final defs = <DictDef>[];
        for (final d in (mm['definitions'] as List? ?? [])) {
          final dd = d as Map<String, dynamic>;
          final def = dd['definition'] as String?;
          if (def == null || def.isEmpty) continue;
          defs.add(DictDef(definition: def, example: dd['example'] as String?));
        }
        if (defs.isNotEmpty) {
          meanings.add(DictMeaning(
            partOfSpeech: (mm['partOfSpeech'] as String?) ?? '',
            definitions: defs,
          ));
        }
      }
    }

    return DictionaryEntry(word: word, phonetic: phonetic, meanings: meanings);
  }
}
