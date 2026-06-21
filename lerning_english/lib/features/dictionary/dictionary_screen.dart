import 'package:dio/dio.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter/material.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/dictionary_repository.dart';
import '../../data/repositories/translation_repository.dart';

/// Hướng tra cứu.
enum _Dir { enToVi, viToEn }

class DictionaryScreen extends StatefulWidget {
  /// Tra sẵn một từ khi mở (vd từ màn học). Null thì để trống chờ gõ.
  final String? initialWord;
  const DictionaryScreen({super.key, this.initialWord});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final _dict = DictionaryRepository();
  final _trans = TranslationRepository();
  final _tts = TtsService();
  final _ctrl = TextEditingController();

  _Dir _dir = _Dir.enToVi;
  bool _loading = false;
  String? _error;

  // Kết quả
  String? _headword; // từ tiếng Anh (để phát âm + tra chi tiết)
  String? _translation; // bản dịch (Việt nếu Anh→Việt, Anh nếu Việt→Anh)
  String? _sourceWord; // từ người dùng nhập
  DictionaryEntry? _entry; // chi tiết Anh-Anh (best-effort)

  @override
  void initState() {
    super.initState();
    final w = widget.initialWord?.trim();
    if (w != null && w.isNotEmpty) {
      _ctrl.text = w;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _search() async {
    final word = _ctrl.text.trim();
    if (word.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _headword = null;
      _translation = null;
      _entry = null;
      _sourceWord = word;
    });
    try {
      String englishWord;
      String translation;
      if (_dir == _Dir.enToVi) {
        englishWord = word;
        translation = await _trans.translate(word, from: 'en', to: 'vi');
      } else {
        // Việt → Anh: dịch sang tiếng Anh rồi lấy từ đó làm headword
        translation = await _trans.translate(word, from: 'vi', to: 'en');
        englishWord = translation;
      }
      // Chi tiết Anh-Anh (phiên âm, định nghĩa, ví dụ) — best-effort.
      DictionaryEntry? entry;
      try {
        entry = await _dict.lookup(englishWord.split(RegExp(r'[,/;]')).first.trim());
      } catch (_) {
        entry = null;
      }
      if (!mounted) return;
      setState(() {
        _headword = englishWord;
        _translation = translation;
        _entry = entry;
      });
    } on DioException {
      if (mounted) setState(() => _error = 'Lỗi kết nối. Kiểm tra lại mạng.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Đã xảy ra lỗi. Thử lại nhé.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Tra từ điển')),
      body: Column(
        children: [
          // ── Toggle hướng dịch ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _dirTab(c, 'Anh → Việt', _Dir.enToVi),
                  _dirTab(c, 'Việt → Anh', _Dir.viToEn),
                ],
              ),
            ),
          ),
          // ── Ô tìm kiếm ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _ctrl,
              autofocus: widget.initialWord == null,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              style: TextStyle(color: c.textMain, fontSize: 16),
              decoration: InputDecoration(
                hintText: _dir == _Dir.enToVi
                    ? 'Nhập từ tiếng Anh…'
                    : 'Nhập từ tiếng Việt…',
                prefixIcon: Icon(Icons.search, color: c.textSub),
                suffixIcon: IconButton(
                  icon: Icon(Icons.arrow_forward_rounded, color: c.primary),
                  onPressed: _search,
                ),
                filled: true,
                fillColor: c.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: c.primary, width: 2),
                ),
              ),
            ),
          ),
          Expanded(child: _body(c)),
        ],
      ),
    );
  }

  Widget _dirTab(AppColors c, String label, _Dir dir) {
    final selected = _dir == dir;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_dir == dir) return;
          setState(() => _dir = dir);
          if (_ctrl.text.trim().isNotEmpty) _search();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? c.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : c.textSub,
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(AppColors c) {
    if (_loading) return const MascotLoader();
    if (_error != null) {
      return _centerHint(c, Icons.search_off, _error!);
    }
    if (_translation == null) {
      return _centerHint(
        c,
        null,
        _dir == _Dir.enToVi
            ? 'Gõ một từ tiếng Anh để xem nghĩa tiếng Việt.'
            : 'Gõ một từ tiếng Việt để xem nghĩa tiếng Anh.',
      );
    }
    return _result(c);
  }

  Widget _centerHint(AppColors c, IconData? icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Icon(icon, size: 48, color: c.textSub)
            else
              const Text('📖', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSub, fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _result(AppColors c) {
    final entry = _entry;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        // ── Thẻ kết quả chính ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.primarySoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hàng: từ tiếng Anh (headword) + loa
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _dir == _Dir.enToVi ? _sourceWord! : _headword!,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: c.textMain,
                          ),
                        ),
                        if (entry?.phonetic != null &&
                            entry!.phonetic!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(entry.phonetic!,
                              style: TextStyle(fontSize: 15, color: c.textSub)),
                        ],
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _tts.speak(_headword!),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration:
                          BoxDecoration(color: c.surface, shape: BoxShape.circle),
                      child: Icon(Icons.volume_up_rounded, color: c.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: c.divider, height: 1),
              const SizedBox(height: 12),
              // Bản dịch
              Text(
                _dir == _Dir.enToVi ? 'Nghĩa tiếng Việt' : 'Tiếng Anh',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.textSub,
                    letterSpacing: 0.5),
              ),
              const SizedBox(height: 4),
              Text(
                _dir == _Dir.enToVi ? _translation! : _headword!,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: c.primary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // ── Chi tiết Anh-Anh (nếu có) ──
        if (entry != null && entry.meanings.isNotEmpty) ...[
          Text('Chi tiết (Anh - Anh)',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: c.textSub)),
          const SizedBox(height: 12),
          for (final m in entry.meanings) ...[
            if (m.partOfSpeech.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(m.partOfSpeech,
                    style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w700,
                        color: c.primary)),
              ),
            for (int i = 0; i < m.definitions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${i + 1}. ',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: c.textSub)),
                        Expanded(
                          child: Text(m.definitions[i].definition,
                              style: TextStyle(
                                  fontSize: 15,
                                  height: 1.4,
                                  color: c.textMain)),
                        ),
                      ],
                    ),
                    if (m.definitions[i].example != null &&
                        m.definitions[i].example!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 20, top: 4),
                        child: Text('"${m.definitions[i].example}"',
                            style: TextStyle(
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: c.textSub,
                                height: 1.4)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
          ],
        ],
      ],
    );
  }
}
