import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Màu chủ đạo người dùng chọn được trong Cài đặt.
enum AppAccent { yellow, purple }

/// Accent đang dùng — cập nhật bởi accentProvider. Dùng cho [kPrimaryGradient]
/// và bóng đổ (những chỗ không có context).
AppAccent kCurrentAccent = AppAccent.yellow;

/// Bảng màu — lấy từ context để tự đổi theo light/dark.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.textMain,
    required this.textSub,
    required this.divider,
    required this.primary,
    required this.primarySoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color textMain;
  final Color textSub;
  final Color divider;
  final Color primary;
  final Color primarySoft;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  // Light: tông vàng bánh mì / mật ong (bread theme).
  static const light = AppColors(
    bg: Color(0xFFFBF6EC),          // #fbf6ec — kem nhạt
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF5EAD6),  // #f5ead6 — lúa mì nhạt
    textMain: Color(0xFF3A2A15),    // #3a2a15 — nâu đậm vỏ bánh
    textSub: Color(0xFF9C8A74),     // #9c8a74 — nâu taupe
    divider: Color(0x22F9A825),     // honey 13%
    primary: Color(0xFFF9A825),     // #f9a825 — vàng marigold tươi
    primarySoft: Color(0x1FF9A825), // honey 12%
    success: Color(0xFF5DAE6A),     // #5dae6a — xanh lá ấm
    warning: Color(0xFFF2913C),     // #f2913c — cam streak (khác primary)
    danger: Color(0xFFE8607D),      // #e8607d — hồng đỏ
    info: Color(0xFF9C8A74),        // same as textSub
  );

  // Dark: nền nâu ấm, primary vàng sáng để dễ đọc.
  static const dark = AppColors(
    bg: Color(0xFF1A1410),
    surface: Color(0xFF241C14),
    surfaceAlt: Color(0xFF2E2419),
    textMain: Color(0xFFF5ECDD),
    textSub: Color(0xFFB5A48C),
    divider: Color(0x33F9A825),
    primary: Color(0xFFFFC247),
    primarySoft: Color(0x1FFFC247),
    success: Color(0xFF5DAE6A),
    warning: Color(0xFFF2913C),
    danger: Color(0xFFE8607D),
    info: Color(0xFFB5A48C),
  );

  // ── Accent TÍM (tùy chọn trong Cài đặt) ──────────────────────────────
  static const purpleLight = AppColors(
    bg: Color(0xFFF0F4FF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE8EAF6),
    textMain: Color(0xFF1A1A2E),
    textSub: Color(0xFF7986CB),
    divider: Color(0x266C63FF),
    primary: Color(0xFF6C63FF),
    primarySoft: Color(0x1A6C63FF),
    success: Color(0xFF4ECDC4),
    warning: Color(0xFFFFD93D),
    danger: Color(0xFFFF6B9D),
    info: Color(0xFF7986CB),
  );

  static const purpleDark = AppColors(
    bg: Color(0xFF0E0E1A),
    surface: Color(0xFF1A1A2E),
    surfaceAlt: Color(0xFF252538),
    textMain: Color(0xFFF0F0FF),
    textSub: Color(0xFF9898C0),
    divider: Color(0x336C63FF),
    primary: Color(0xFF8B83FF),
    primarySoft: Color(0x1A8B83FF),
    success: Color(0xFF4ECDC4),
    warning: Color(0xFFFFD93D),
    danger: Color(0xFFFF6B9D),
    info: Color(0xFF9898C0),
  );

  /// Chọn bảng màu theo accent + sáng/tối.
  static AppColors resolve(AppAccent accent, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    switch (accent) {
      case AppAccent.purple:
        return isDark ? purpleDark : purpleLight;
      case AppAccent.yellow:
        return isDark ? dark : light;
    }
  }

  @override
  AppColors copyWith({
    Color? bg, Color? surface, Color? surfaceAlt,
    Color? textMain, Color? textSub, Color? divider,
    Color? primary, Color? primarySoft,
    Color? success, Color? warning, Color? danger, Color? info,
  }) => AppColors(
    bg: bg ?? this.bg, surface: surface ?? this.surface,
    surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    textMain: textMain ?? this.textMain, textSub: textSub ?? this.textSub,
    divider: divider ?? this.divider, primary: primary ?? this.primary,
    primarySoft: primarySoft ?? this.primarySoft,
    success: success ?? this.success, warning: warning ?? this.warning,
    danger: danger ?? this.danger, info: info ?? this.info,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      textMain: Color.lerp(textMain, other.textMain, t)!,
      textSub: Color.lerp(textSub, other.textSub, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

ThemeData _buildTheme(AppColors c, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
    ).copyWith(
      primary: c.primary,
      surface: c.surface,
      onSurface: c.textMain,
      outline: c.textSub,
      outlineVariant: c.divider,
    ),
    textTheme: GoogleFonts.nunitoTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(bodyColor: c.textMain, displayColor: c.textMain),
    cardTheme: CardThemeData(
      elevation: 0,
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: c.divider, width: 1),
      ),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: c.bg,
      foregroundColor: c.textMain,
      titleTextStyle: GoogleFonts.nunito(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: c.textMain,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: c.surface,
        foregroundColor: c.textMain,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.divider, width: 1),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.primarySoft,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: c.primary);
        }
        return TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.textSub);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: c.primary, size: 24);
        }
        return IconThemeData(color: c.textSub, size: 24);
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.primarySoft,
      labelStyle: TextStyle(color: c.primary, fontSize: 12, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
    dividerTheme: DividerThemeData(color: c.divider, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.divider, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.divider, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
      hintStyle: TextStyle(color: c.textSub, fontSize: 16),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.divider, width: 1),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: c.divider, width: 1),
      ),
    ),
  );
}

// Mặc định (vàng) — giữ cho code cũ tham chiếu.
final lightTheme = _buildTheme(AppColors.light, Brightness.light);
final darkTheme = _buildTheme(AppColors.dark, Brightness.dark);

/// Dựng theme theo accent người dùng chọn.
ThemeData buildLightTheme(AppAccent a) =>
    _buildTheme(AppColors.resolve(a, Brightness.light), Brightness.light);
ThemeData buildDarkTheme(AppAccent a) =>
    _buildTheme(AppColors.resolve(a, Brightness.dark), Brightness.dark);

/// Bóng đổ nhẹ tông tím — theo Figma (không dùng hard shadow đen).
List<BoxShadow> cardShadow(AppColors c, {bool isDark = false}) {
  if (isDark) {
    return [BoxShadow(
      color: Colors.black.withValues(alpha: 0.25),
      blurRadius: 16,
      offset: const Offset(0, 4),
    )];
  }
  return [BoxShadow(
    color: kAccentColor.withValues(alpha: 0.08),
    blurRadius: 16,
    offset: const Offset(0, 4),
  )];
}

/// Màu primary của accent đang chọn (cho những chỗ không có context).
Color get kAccentColor =>
    kCurrentAccent == AppAccent.purple ? const Color(0xFF6C63FF) : const Color(0xFFF9A825);

/// Card decoration chuẩn Figma: nền trắng + viền tím nhạt + bóng tím mờ.
BoxDecoration figmaCard(
  AppColors c, {
  Color? color,
  double radius = 16,
  bool isDark = false,
}) =>
    BoxDecoration(
      color: color ?? c.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.divider, width: 1),
      boxShadow: cardShadow(c, isDark: isDark),
    );

// Alias cho code cũ tham chiếu cartoonBox — chuyển sang figmaCard.
BoxDecoration cartoonBox(
  AppColors c, {
  Color? color,
  double radius = 16,
  bool isDark = false,
}) => figmaCard(c, color: color, radius: radius, isDark: isDark);

/// Gradient chủ đạo — đổi theo accent người dùng chọn.
LinearGradient get kPrimaryGradient => LinearGradient(
      colors: kCurrentAccent == AppAccent.purple
          ? const [Color(0xFF5C55E8), Color(0xFF8B82F5)] // tím
          : const [Color(0xFFFFC02E), Color(0xFFF5870C)], // vàng
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

/// Nunito Black cho heading display — dùng inline khi cần.
TextStyle displayHeading({double size = 24, Color? color}) =>
    GoogleFonts.nunito(fontSize: size, fontWeight: FontWeight.w900, color: color);
