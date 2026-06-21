import 'package:flutter/material.dart';
import '../services/phonetic_service.dart';

/// Hiển thị phiên âm IPA của [word] (tải bất đồng bộ, có cache).
/// Chưa có / không tìm thấy → không chiếm chỗ.
class IpaText extends StatefulWidget {
  final String word;
  final TextStyle? style;
  const IpaText(this.word, {super.key, this.style});

  @override
  State<IpaText> createState() => _IpaTextState();
}

class _IpaTextState extends State<IpaText> {
  String? _ipa;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(IpaText old) {
    super.didUpdateWidget(old);
    if (old.word != widget.word) {
      _ipa = null;
      _load();
    }
  }

  Future<void> _load() async {
    final p = await PhoneticService.instance.ipa(widget.word);
    if (mounted) setState(() => _ipa = p);
  }

  @override
  Widget build(BuildContext context) {
    if (_ipa == null) return const SizedBox.shrink();
    return Text(_ipa!, style: widget.style);
  }
}
