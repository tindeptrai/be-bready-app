import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../data/repositories/auth_repository.dart';

class _Page {
  final String asset;
  final String title;
  final String body;
  const _Page(this.asset, this.title, this.body);
}

const _pages = [
  _Page('assets/mascot_happy.png', 'Học theo ngữ cảnh',
      'Mỗi từ gắn với hình ảnh và câu ví dụ thật — nhớ nhanh, nhớ lâu hơn.'),
  _Page('assets/mascot_think.png', 'Ôn đúng lúc sắp quên',
      'Bready tự lên lịch ôn theo trí nhớ của bạn (Golden Time). Không học vẹt.'),
  _Page('assets/mascot_celebrate.png', 'Mỗi ngày 5 phút',
      'Giữ streak, xem tiến bộ và biến việc học thành thói quen vui.'),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _index = 0;
  bool _loading = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _finish() {
    Hive.box('settings').put('onboardingDone', true);
  }

  void _toLogin() {
    _finish();
    Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _tryAsGuest() async {
    _finish();
    setState(() => _loading = true);
    try {
      await AuthRepository().guestLogin();
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tạo được phiên học thử. Thử lại nhé.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isLast = _index == _pages.length - 1;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Skip
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _toLogin,
                child: Text('Bỏ qua', style: TextStyle(color: c.textSub)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(p.asset, height: 180),
                        const SizedBox(height: 32),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: c.textMain,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          p.body,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15, height: 1.5, color: c.textSub),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _index ? c.primary : c.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Pressable(
                onTap: _loading
                    ? null
                    : () {
                        if (isLast) {
                          _toLogin();
                        } else {
                          _pc.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: kPrimaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    isLast ? 'Đăng nhập / Đăng ký' : 'Tiếp tục',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            // Guest
            TextButton(
              onPressed: _loading ? null : _tryAsGuest,
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Học thử ngay (không cần tài khoản)',
                      style: TextStyle(
                          color: c.primary, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
