import 'package:flutter/material.dart';

/// Số đếm tăng dần từ 0 → [value] bằng TweenAnimationBuilder.
class CountUpText extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;
  final String Function(int)? formatter;

  const CountUpText({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 800),
    this.formatter,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: duration,
      builder: (_, v, __) => Text(
        formatter != null ? formatter!(v) : '$v',
        style: style,
      ),
    );
  }
}
