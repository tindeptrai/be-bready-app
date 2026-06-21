import 'package:flutter/material.dart';
import '../services/sound_service.dart';

/// Widget co nhẹ khi nhấn (scale 0.97, 100ms) — thay cho GestureDetector trần.
/// Tự phát âm thanh "tick" khi bấm (trừ khi tắt qua [sound]).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool sound;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.sound = true,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (widget.sound) SoundService.instance.tick();
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
