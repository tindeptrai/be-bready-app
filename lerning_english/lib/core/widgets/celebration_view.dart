import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import 'count_up_text.dart';
import 'pressable.dart';

class CelebrationStat {
  final String label;
  final int value;
  final String Function(int)? formatter;

  const CelebrationStat({
    required this.label,
    required this.value,
    this.formatter,
  });
}

/// Màn ăn mừng dùng chung: confetti + icon + số liệu reveal so le + nút quay lại.
class CelebrationView extends StatefulWidget {
  final IconData icon;
  final String title;
  final List<CelebrationStat> stats;
  final VoidCallback onBack;
  final Color? iconColor;

  /// Nếu có: hiện ảnh mascot thay cho vòng tròn gradient + icon.
  final String? imageAsset;

  const CelebrationView({
    super.key,
    required this.icon,
    required this.title,
    required this.stats,
    required this.onBack,
    this.iconColor,
    this.imageAsset,
  });

  @override
  State<CelebrationView> createState() => _CelebrationViewState();
}

class _CelebrationViewState extends State<CelebrationView> {
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    WidgetsBinding.instance.addPostFrameCallback((_) => _confetti.play());
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 30,
            maxBlastForce: 20,
            minBlastForce: 8,
            emissionFrequency: 0.05,
            colors: [c.primary, c.success, c.warning, c.info],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Mascot (nếu có) hoặc icon vòng tròn gradient — scale-in
                  (widget.imageAsset != null
                          ? Image.asset(
                              widget.imageAsset!,
                              height: 140,
                              fit: BoxFit.contain,
                            )
                          : Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                gradient: kPrimaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: const [BoxShadow(color: Color(0x446C63FF), blurRadius: 20, offset: Offset(0, 8))],
                              ),
                              child: Icon(widget.icon, size: 48, color: Colors.white),
                            ))
                      .animate()
                      .scale(
                        begin: const Offset(0.3, 0.3),
                        end: const Offset(1, 1),
                        duration: 600.ms,
                        curve: Curves.elasticOut,
                      ),
                  const SizedBox(height: 24),
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: c.textMain,
                    ),
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(delay: 300.ms, duration: 400.ms),
                  const SizedBox(height: 32),
                  // Số liệu reveal so le
                  ...widget.stats.asMap().entries.map((e) {
                    final idx = e.key;
                    final stat = e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CountUpText(
                            value: stat.value,
                            formatter: stat.formatter,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: c.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            stat.label,
                            style: TextStyle(fontSize: 16, color: c.textSub),
                          ),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(delay: Duration(milliseconds: 500 + idx * 150))
                        .slideY(begin: 0.2, end: 0);
                  }),
                  const SizedBox(height: 48),
                  Pressable(
                    onTap: widget.onBack,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: kPrimaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [BoxShadow(color: Color(0x446C63FF), blurRadius: 12, offset: Offset(0, 4))],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Quay lại',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 800.ms, duration: 400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
