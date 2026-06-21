import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/network/token_storage.dart';
import '../../data/repositories/auth_repository.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late int _cardsPerDay;
  late bool _notifEnabled;
  late bool _soundEnabled;
  late int _reminderHour;
  late String _companion; // 'happy' | 'think' | 'celebrate' | 'sleep'
  late String _userName;
  late String _userUsername;

  @override
  void initState() {
    super.initState();
    final box = Hive.box('settings');
    _cardsPerDay = box.get('cardsPerDay', defaultValue: 20) as int;
    _notifEnabled = box.get('notifEnabled', defaultValue: true) as bool;
    _soundEnabled = box.get('soundEnabled', defaultValue: true) as bool;
    _reminderHour = box.get('reminderHour', defaultValue: 20) as int;
    _companion = box.get('companion', defaultValue: 'happy') as String;
    _userName = box.get('userName', defaultValue: 'Học Viên') as String;
    _userUsername = box.get('userUsername', defaultValue: '') as String;
    // Đồng bộ lại hồ sơ từ server (cho user đã đăng nhập sẵn từ trước).
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    await AuthRepository().fetchMe();
    if (!mounted) return;
    final box = Hive.box('settings');
    setState(() {
      _userName = box.get('userName', defaultValue: 'Học Viên') as String;
      _userUsername = box.get('userUsername', defaultValue: '') as String;
    });
  }

  void _save(String key, dynamic value) {
    Hive.box('settings').put(key, value); // local-first
    ApiClient().dio.put(ApiEndpoints.settings, data: {key: value}); // background sync
  }

  Future<void> _logout() async {
    await TokenStorage().deleteToken();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  Future<void> _scheduleNotif(bool enabled) async {
    try {
      if (!enabled) {
        await NotificationService.instance.cancelAll(); // tắt → hủy lịch
        return;
      }
      await NotificationService.instance
          .scheduleDailyReminder(hour: _reminderHour, name: _userName);
    } catch (_) {}
  }

  Future<void> _pickReminderHour() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: 0),
      helpText: 'Giờ nhắc ôn tập hằng ngày',
    );
    if (picked == null) return;
    setState(() => _reminderHour = picked.hour);
    _save('reminderHour', picked.hour);
    if (_notifEnabled) _scheduleNotif(true); // đặt lại theo giờ mới
  }

  int _daysJoined() => 1; // streak từ server, dùng tạm

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Text(
                'Cài Đặt ⚙️',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: c.textMain,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Cá nhân hóa trải nghiệm',
                style: TextStyle(fontSize: 14, color: c.textSub),
              ),
              const SizedBox(height: 20),

              // ── Profile Card ──
              _ProfileCard(
                  name: _userName,
                  username: _userUsername,
                  daysJoined: _daysJoined(),
                  companionKey: _companion)
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 16),

              // ── Daily Goal ──
              _DailyGoalCard(
                selected: _cardsPerDay,
                onSelect: (v) {
                  setState(() => _cardsPerDay = v);
                  _save('cardsPerDay', v);
                },
              )
                  .animate(delay: 60.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 16),

              // ── Toggles ──
              _ToggleCard(
                notifEnabled: _notifEnabled,
                soundEnabled: _soundEnabled,
                isDark: isDark,
                onNotifChanged: (v) {
                  setState(() => _notifEnabled = v);
                  _save('notifEnabled', v);
                  _scheduleNotif(v);
                },
                onSoundChanged: (v) {
                  setState(() => _soundEnabled = v);
                  _save('soundEnabled', v);
                },
                onDarkChanged: (v) => ref
                    .read(themeModeProvider.notifier)
                    .setMode(v ? ThemeMode.dark : ThemeMode.light),
              )
                  .animate(delay: 120.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              // ── Giờ nhắc (chỉ khi bật thông báo) ──
              if (_notifEnabled) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickReminderHour,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: figmaCard(c),
                    child: Row(
                      children: [
                        Text('⏰', style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Giờ nhắc ôn tập',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: c.textMain)),
                        ),
                        Text(
                          '${_reminderHour.toString().padLeft(2, '0')}:00',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: c.primary),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, color: c.textSub, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // ── Màu chủ đạo ──
              _AccentCard(
                selected: ref.watch(accentProvider),
                onSelect: (a) =>
                    ref.read(accentProvider.notifier).setAccent(a),
              )
                  .animate(delay: 150.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 16),

              // ── Companion ──
              _CompanionCard(
                selected: _companion,
                onSelect: (v) {
                  setState(() => _companion = v);
                  _save('companion', v);
                },
              )
                  .animate(delay: 180.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 16),

              // ── More Options ──
              _MoreOptionsCard()
                  .animate(delay: 240.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 24),

              // ── Logout ──
              GestureDetector(
                onTap: _logout,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: c.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.danger.withValues(alpha: 0.3)),
                  ),
                  child: Center(
                    child: Text(
                      'Đăng xuất',
                      style: TextStyle(
                        color: c.danger,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile Card — gradient tím, mascot, tên/cấp/ngày
// ─────────────────────────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final String name;
  final String username;
  final int daysJoined;
  final String companionKey;
  const _ProfileCard({
    required this.name,
    required this.username,
    required this.daysJoined,
    required this.companionKey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: kPrimaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF9A825).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Mascot avatar
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                _companionAssetKey(companionKey),
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Học Viên' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                if (username.isNotEmpty)
                  Text(
                    '@$username',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  'Tham gia $daysJoined ngày trước',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Daily Goal Card — 4 chips: 10, 20, 30, 50
// ─────────────────────────────────────────────────────────────────────────────
class _DailyGoalCard extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _DailyGoalCard({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const options = [10, 20, 30, 50];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🎯 Mục Tiêu Hàng Ngày',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: c.textMain,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: options.map((n) {
              final isSelected = selected == n;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(n),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? c.primary : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        '$n',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: isSelected ? Colors.white : c.textSub,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'từ / ngày',
              style: TextStyle(fontSize: 12, color: c.textSub),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Toggle Card — thông báo, âm thanh, dark mode
// ─────────────────────────────────────────────────────────────────────────────
class _ToggleCard extends StatelessWidget {
  final bool notifEnabled;
  final bool soundEnabled;
  final bool isDark;
  final ValueChanged<bool> onNotifChanged;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onDarkChanged;

  const _ToggleCard({
    required this.notifEnabled,
    required this.soundEnabled,
    required this.isDark,
    required this.onNotifChanged,
    required this.onSoundChanged,
    required this.onDarkChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: figmaCard(c),
      child: Column(
        children: [
          _ToggleRow(
            emoji: '🔔',
            title: 'Thông Báo Nhắc Nhở',
            subtitle: 'Nhắc bạn học mỗi ngày',
            value: notifEnabled,
            onChanged: onNotifChanged,
          ),
          Divider(height: 1, color: c.divider, indent: 16, endIndent: 16),
          _ToggleRow(
            emoji: '🔊',
            title: 'Âm Thanh',
            subtitle: 'Phát âm và hiệu ứng',
            value: soundEnabled,
            onChanged: onSoundChanged,
          ),
          Divider(height: 1, color: c.divider, indent: 16, endIndent: 16),
          _ToggleRow(
            emoji: '🌙',
            title: 'Chủ Đề Tối',
            subtitle: 'Nhẹ mắt khi học ban đêm',
            value: isDark,
            onChanged: onDarkChanged,
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: c.textMain,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: c.textSub),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: c.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

String _companionAssetKey(String key) {
  switch (key) {
    case 'think': return 'assets/mascot_think.png';
    case 'celebrate': return 'assets/mascot_celebrate.png';
    case 'sleep': return 'assets/mascot_sleep.png';
    default: return 'assets/mascot_banner.png';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Companion Card — 4 mascot options
// ─────────────────────────────────────────────────────────────────────────────
const _kCompanions = [
  ('happy', 'assets/mascot_happy.png', 'Vui Vẻ', Color(0xFFF9A825)),
  ('think', 'assets/mascot_think.png', 'Suy Nghĩ', Color(0xFFFF6B9D)),
  ('celebrate', 'assets/mascot_celebrate.png', 'Ăn Mừng', Color(0xFF4ECDC4)),
  ('sleep', 'assets/mascot_sleep.png', 'Ngủ', Color(0xFF9B8ECF)),
];

// ─────────────────────────────────────────────────────────────────────────────
// Màu chủ đạo — Vàng (bánh mì) / Tím
// ─────────────────────────────────────────────────────────────────────────────
class _AccentCard extends StatelessWidget {
  final AppAccent selected;
  final ValueChanged<AppAccent> onSelect;
  const _AccentCard({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const options = [
      (AppAccent.yellow, 'Vàng', [Color(0xFFFFC02E), Color(0xFFF5870C)]),
      (AppAccent.purple, 'Tím', [Color(0xFF5C55E8), Color(0xFF8B82F5)]),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Màu Chủ Đạo',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: c.textMain)),
          const SizedBox(height: 4),
          Text('Chọn tông màu yêu thích',
              style: TextStyle(fontSize: 12, color: c.textSub)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (accent, label, colors) in options) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => onSelect(accent),
                    child: Container(
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: colors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected == accent ? c.textMain : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (selected == accent)
                            const Icon(Icons.check_circle,
                                color: Colors.white, size: 22)
                          else
                            const SizedBox(height: 22),
                          const SizedBox(height: 4),
                          Text(label,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ),
                if (accent != options.last.$1) const SizedBox(width: 12),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _CompanionCard({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🐾 Bạn Đồng Hành',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: c.textMain,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: _kCompanions.map((data) {
              final (key, assetPath, label, color) = data;
              final isSelected = selected == key;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? color.withValues(alpha: 0.15)
                          : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: isSelected
                          ? Border.all(color: color, width: 2)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Image.asset(assetPath, width: 48, height: 48),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? color : c.textSub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// More Options Card — nav items với chevron
// ─────────────────────────────────────────────────────────────────────────────
const _kMoreOptions = [
  ('📖 Hướng Dẫn Sử Dụng', true),
  ('⭐ Đánh Giá App', true),
  ('💌 Liên Hệ Hỗ Trợ', true),
  ('🔒 Chính Sách Bảo Mật', false),
];

class _MoreOptionsCard extends StatelessWidget {
  const _MoreOptionsCard();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: figmaCard(c),
      child: Column(
        children: _kMoreOptions.asMap().entries.map((e) {
          final (label, hasDivider) = e.value;
          final isLast = e.key == _kMoreOptions.length - 1;
          return Column(
            children: [
              InkWell(
                onTap: () {},
                borderRadius: BorderRadius.vertical(
                  top: e.key == 0 ? const Radius.circular(16) : Radius.zero,
                  bottom: isLast ? const Radius.circular(16) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.textMain,
                          ),
                        ),
                      ),
                      Text(
                        '›',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: c.textSub,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(height: 1, color: c.divider, indent: 16, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}
