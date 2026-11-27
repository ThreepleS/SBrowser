import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Color Palette ──────────────────────────────────────────────────────────
  static const Color _darkBg = Color(0xFF0D0D12);
  static const Color _darkSurface = Color(0xFF16161E);
  static const Color _darkCard = Color(0xFF1E1E2A);
  static const Color _darkBorder = Color(0xFF2A2A3A);

  static const Color _accentPrimary = Color(0xFF7C6CF8);   // фиолетовый
  static const Color _accentSecondary = Color(0xFF4ECDC4); // бирюзовый
  static const Color _accentTertiary = Color(0xFFFF6B9D);  // розовый

  static const Color _textPrimary = Color(0xFFF0F0FF);
  static const Color _textSecondary = Color(0xFF9090AA);
  static const Color _textMuted = Color(0xFF5A5A72);

  // ── Text Theme ─────────────────────────────────────────────────────────────
  static TextTheme _buildTextTheme(Color baseColor) {
    return GoogleFonts.interTextTheme().copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: baseColor,
        letterSpacing: -0.5,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: baseColor,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: baseColor,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: baseColor.withOpacity(0.6),
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: baseColor.withOpacity(0.5),
        letterSpacing: 0.5,
      ),
    );
  }

  // ── Dark Theme (Primary) ───────────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: _accentPrimary,
        secondary: _accentSecondary,
        tertiary: _accentTertiary,
        surface: _darkSurface,
        onSurface: _textPrimary,
        outline: _darkBorder,
      ),
      scaffoldBackgroundColor: _darkBg,
      textTheme: _buildTextTheme(_textPrimary),
      iconTheme: const IconThemeData(color: _textSecondary, size: 20),

      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _textPrimary,
      ),

      // Input
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _accentPrimary, width: 1.5),
        ),
        hintStyle: const TextStyle(color: _textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),

      // Card
      cardTheme: CardThemeData(
        color: _darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _darkBorder, width: 1),
        ),
      ),

      // ElevatedButton
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _accentPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // Divider
      dividerTheme: const DividerThemeData(color: _darkBorder, thickness: 1),

      extensions: const [SBrowserColors()],
    );
  }

  // ── Light Theme ────────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: _accentPrimary,
        secondary: _accentSecondary,
        surface: Colors.white,
        onSurface: const Color(0xFF1A1A2E),
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F5FA),
      textTheme: _buildTextTheme(const Color(0xFF1A1A2E)),
    );
  }
}

// ── Custom Theme Extension ─────────────────────────────────────────────────
@immutable
class SBrowserColors extends ThemeExtension<SBrowserColors> {
  const SBrowserColors({
    this.glassBg = const Color(0x1AFFFFFF),
    this.glassBorder = const Color(0x33FFFFFF),
    this.tabActive = const Color(0xFF7C6CF8),
    this.tabInactive = const Color(0xFF2A2A3A),
    this.addressBar = const Color(0xFF16161E),
    this.aiOrb = const Color(0xFF7C6CF8),
  });

  final Color glassBg;
  final Color glassBorder;
  final Color tabActive;
  final Color tabInactive;
  final Color addressBar;
  final Color aiOrb;

  @override
  SBrowserColors copyWith({
    Color? glassBg,
    Color? glassBorder,
    Color? tabActive,
    Color? tabInactive,
    Color? addressBar,
    Color? aiOrb,
  }) {
    return SBrowserColors(
      glassBg: glassBg ?? this.glassBg,
      glassBorder: glassBorder ?? this.glassBorder,
      tabActive: tabActive ?? this.tabActive,
      tabInactive: tabInactive ?? this.tabInactive,
      addressBar: addressBar ?? this.addressBar,
      aiOrb: aiOrb ?? this.aiOrb,
    );
  }

  @override
  SBrowserColors lerp(ThemeExtension<SBrowserColors>? other, double t) {
    if (other is! SBrowserColors) return this;
    return SBrowserColors(
      glassBg: Color.lerp(glassBg, other.glassBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      tabActive: Color.lerp(tabActive, other.tabActive, t)!,
      tabInactive: Color.lerp(tabInactive, other.tabInactive, t)!,
      addressBar: Color.lerp(addressBar, other.addressBar, t)!,
      aiOrb: Color.lerp(aiOrb, other.aiOrb, t)!,
    );
  }
}
