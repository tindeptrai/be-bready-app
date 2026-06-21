import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Loading dùng mascot "thinking" thay cho CircularProgressIndicator.
/// Nhún + phồng nhẹ lặp lại để trông như đang suy nghĩ.
class MascotLoader extends StatelessWidget {
  final double size;
  final String? message;
  const MascotLoader({super.key, this.size = 96, this.message});

  @override
  Widget build(BuildContext context) {
    final loop = Image.asset('assets/mascot_think.png', height: size)
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(
          begin: 0.94,
          end: 1.06,
          duration: 700.ms,
          curve: Curves.easeInOut,
        )
        .moveY(begin: 4, end: -6, duration: 700.ms, curve: Curves.easeInOut);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          loop,
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
