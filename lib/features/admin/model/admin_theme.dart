import 'package:flutter/material.dart';

/// Centralised admin-panel colour palette.
///
/// All admin feature widgets reference these constants via
/// `AdminTheme.primaryOrange`, etc.  The previous approach of private
/// `_AdminAppState` statics is replaced by this public, importable class.
class AdminTheme {
  AdminTheme._(); // prevent instantiation

  static bool _isDark = false;
  static bool get isDark => _isDark;

  static void update(bool dark) {
    _isDark = dark;
  }

  // ── Brand / Primary ────────────────────────────────────────────────
  static const Color primaryOrange = Color(0xFFF35535);
  static const Color primaryLight = Color(0xFFFF8B5E);
  static const Color primaryDark = Color(0xFFCC552A);
  static const Color accentOrange = Color(0xFFFF914D);
  static const Color onPrimary = Colors.white;

  // ── Neutrals (Dynamically adapt to Light / Dark mode) ──────────────
  static Color get white => _isDark ? const Color(0xFF181B26) : Colors.white;
  static Color get backgroundWhite => _isDark ? const Color(0xFF0F1117) : const Color(0xFFFFFFFF);
  static Color get surfaceWhite => _isDark ? const Color(0xFF181B26) : const Color(0xFFFFFFFF);
  static Color get cardWhite => _isDark ? const Color(0xFF181B26) : const Color(0xFFFEFEFE);
  static Color get contentBg => _isDark ? const Color(0xFF0F1117) : const Color(0xFFF8FAFC);

  // ── Text ───────────────────────────────────────────────────────────
  static Color get textDark => _isDark ? const Color(0xFFF8FAFC) : const Color(0xFF2D3748);
  static Color get textMedium => _isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4A5568);
  static Color get textLight => _isDark ? const Color(0xFF94A3B8) : const Color(0xFF718096);

  // ── Border ─────────────────────────────────────────────────────────
  static Color get borderColor => _isDark ? const Color(0xFF2A2F40) : const Color(0xFFE2E8F0);

  // ── Semantic ───────────────────────────────────────────────────────
  static const Color successGreen = Color(0xFF38A169);
  static const Color warningAmber = Color(0xFFED8936);
  static const Color errorRed = Color(0xFFE53E3E);
  static const Color infoBlue = Color(0xFF3182CE);

  // ── Sidebar ────────────────────────────────────────────────────────
  /// Background used as the sidebar background.
  static Color get sidebarBg => _isDark ? const Color(0xFF181B26) : const Color(0xFFFFFFFF);

  /// Slightly darker surface inside the sidebar (footer bg).
  static Color get sidebarSurface => _isDark ? const Color(0xFF222636) : const Color(0xFFF8FAFC);

  /// Subtle separator/border inside the sidebar.
  static Color get sidebarBorder => _isDark ? const Color(0xFF2A2F40) : const Color(0xFFE2E8F0);

  /// Default text & icon colour on the sidebar.
  static Color get sidebarText => _isDark ? const Color(0xFF94A3B8) : const Color(0xFF718096);

  /// Active / highlighted text & icon colour on the sidebar.
  static Color get sidebarTextActive => _isDark ? const Color(0xFFF8FAFC) : const Color(0xFF2D3748);
}
