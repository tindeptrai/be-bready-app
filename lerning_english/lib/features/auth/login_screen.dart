import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/sound_service.dart';
import '../../data/repositories/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _repo = AuthRepository();

  // Login form
  final _loginUser = TextEditingController();
  final _loginPass = TextEditingController();

  // Register form
  final _regName = TextEditingController();
  final _regUser = TextEditingController();
  final _regPass = TextEditingController();
  final _regPassConfirm = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (_tab.indexIsChanging) setState(() => _error = null);
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    _loginUser.dispose();
    _loginPass.dispose();
    _regName.dispose();
    _regUser.dispose();
    _regPass.dispose();
    _regPassConfirm.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final user = _loginUser.text.trim();
    if (user.isEmpty || _loginPass.text.isEmpty) {
      setState(() => _error = 'Nhập username và mật khẩu nhé.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repo.login(user, _loginPass.text);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } on DioException catch (e) {
      setState(() => _error = _parseError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _guestLogin() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repo.guestLogin();
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tạo được phiên học thử. Thử lại nhé.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _register() async {
    final name = _regName.text.trim();
    final user = _regUser.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Tên hiển thị tối thiểu 2 ký tự.');
      return;
    }
    if (user.length < 3) {
      setState(() => _error = 'Username tối thiểu 3 ký tự.');
      return;
    }
    if (_regPass.text.length < 6) {
      setState(() => _error = 'Mật khẩu tối thiểu 6 ký tự.');
      return;
    }
    if (_regPass.text != _regPassConfirm.text) {
      setState(() => _error = 'Mật khẩu xác nhận không khớp.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repo.register(name, user, _regPass.text);
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } on DioException catch (e) {
      setState(() => _error = _parseError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _parseError(DioException e) {
    final msg = e.response?.data?['message'];
    if (msg is String) return msg;
    if (msg is List && msg.isNotEmpty) return msg.first.toString();
    if (e.response?.statusCode == 409) return 'Username này đã có người dùng.';
    if (e.response?.statusCode == 401) return 'Sai username hoặc mật khẩu.';
    return 'Lỗi kết nối. Kiểm tra lại mạng.';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              // ── Header gradient ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 36),
                decoration: BoxDecoration(
                  gradient: kPrimaryGradient,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(32),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(8),
                      child: Image.asset('assets/mascot_happy.png',
                          fit: BoxFit.contain),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Bready',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Học từ vựng thông minh mỗi ngày',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Card chứa tab + form ──
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: figmaCard(c, radius: 24, isDark: isDark),
                child: Column(
                  children: [
                    // Tab switcher kiểu segmented
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TabBar(
                        controller: _tab,
                        indicator: BoxDecoration(
                          color: c.primary,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelColor: Colors.white,
                        unselectedLabelColor: c.textSub,
                        labelStyle: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                        dividerColor: Colors.transparent,
                        splashBorderRadius: BorderRadius.circular(11),
                        tabs: const [
                          Tab(text: 'Đăng nhập'),
                          Tab(text: 'Đăng ký'),
                        ],
                      ),
                    ),

                    // Error banner
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      child: _error == null
                          ? const SizedBox(width: double.infinity)
                          : Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: c.danger.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline,
                                      color: c.danger, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: TextStyle(
                                          color: c.danger, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),

                    const SizedBox(height: 16),

                    // Form theo tab (chiều cao tự co theo nội dung)
                    AnimatedBuilder(
                      animation: _tab,
                      builder: (_, __) => IndexedStack(
                        index: _tab.index,
                        sizing: StackFit.loose,
                        children: [
                          _LoginForm(
                            userCtrl: _loginUser,
                            passCtrl: _loginPass,
                            loading: _loading,
                            onSubmit: _login,
                          ),
                          _RegisterForm(
                            nameCtrl: _regName,
                            userCtrl: _regUser,
                            passCtrl: _regPass,
                            passConfirmCtrl: _regPassConfirm,
                            loading: _loading,
                            onSubmit: _register,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _loading ? null : _guestLogin,
                child: Text(
                  'Học thử ngay (không cần tài khoản)',
                  style: TextStyle(
                      color: c.primary, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  final TextEditingController userCtrl;
  final TextEditingController passCtrl;
  final bool loading;
  final VoidCallback onSubmit;

  const _LoginForm({
    required this.userCtrl,
    required this.passCtrl,
    required this.loading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('login'),
      children: [
        _Field(
          ctrl: userCtrl,
          label: 'Username',
          icon: Icons.alternate_email,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _Field(
          ctrl: passCtrl,
          label: 'Mật khẩu',
          icon: Icons.lock_outline,
          obscure: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: 22),
        _SubmitButton(loading: loading, label: 'Đăng nhập', onTap: onSubmit),
      ],
    );
  }
}

class _RegisterForm extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController userCtrl;
  final TextEditingController passCtrl;
  final TextEditingController passConfirmCtrl;
  final bool loading;
  final VoidCallback onSubmit;

  const _RegisterForm({
    required this.nameCtrl,
    required this.userCtrl,
    required this.passCtrl,
    required this.passConfirmCtrl,
    required this.loading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('register'),
      children: [
        _Field(
          ctrl: nameCtrl,
          label: 'Tên hiển thị',
          icon: Icons.person_outline,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _Field(
          ctrl: userCtrl,
          label: 'Username',
          icon: Icons.alternate_email,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_.]')),
          ],
        ),
        const SizedBox(height: 12),
        _Field(
          ctrl: passCtrl,
          label: 'Mật khẩu (tối thiểu 6 ký tự)',
          icon: Icons.lock_outline,
          obscure: true,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _Field(
          ctrl: passConfirmCtrl,
          label: 'Xác nhận mật khẩu',
          icon: Icons.lock_outline,
          obscure: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
        ),
        const SizedBox(height: 22),
        _SubmitButton(loading: loading, label: 'Tạo tài khoản', onTap: onSubmit),
      ],
    );
  }
}

class _Field extends StatefulWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  const _Field({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.inputFormatters,
  });

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return TextField(
      controller: widget.ctrl,
      obscureText: _hidden,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      inputFormatters: widget.inputFormatters,
      style: TextStyle(color: c.textMain, fontSize: 15),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(color: c.textSub, fontSize: 14),
        prefixIcon: Icon(widget.icon, color: c.textSub, size: 20),
        suffixIcon: widget.obscure
            ? IconButton(
                icon: Icon(
                  _hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: c.textSub,
                  size: 20,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
        filled: true,
        fillColor: c.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.primary, width: 2),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final bool loading;
  final String label;
  final VoidCallback onTap;

  const _SubmitButton(
      {required this.loading, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : SoundService.instance.tap(onTap),
      child: Opacity(
        opacity: loading ? 0.6 : 1,
        child: Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            gradient: kPrimaryGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF5870C).withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
