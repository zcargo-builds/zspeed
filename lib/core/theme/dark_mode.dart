import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

const Color darkBackground = Color(0xFF0F1117);
const Color darkSurface = Color(0xFF181B26);
const Color darkCard = Color(0xFF181B26);
const Color darkElevated = Color(0xFF222636);
const Color darkDivider = Color(0xFF2A2F40);
const Color brandPrimary = Color(0xFFF35535);

ThemeData darkMode = ThemeData(
  brightness: Brightness.dark,
  primaryColor: brandPrimary,
  scaffoldBackgroundColor: darkBackground,
  canvasColor: darkBackground,
  cardColor: darkCard,
  dividerColor: darkDivider,
  fontFamily: 'Cairo',
  appBarTheme: const AppBarTheme(
    backgroundColor: darkBackground,
    foregroundColor: Colors.white,
    elevation: 0,
    iconTheme: IconThemeData(color: Colors.white),
  ),
  cardTheme: const CardThemeData(
    color: darkCard,
    elevation: 0,
    margin: EdgeInsets.zero,
  ),
  drawerTheme: const DrawerThemeData(
    backgroundColor: darkSurface,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: darkSurface,
    modalBackgroundColor: darkSurface,
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: darkSurface,
    selectedItemColor: brandPrimary,
    unselectedItemColor: Color(0xFF94A3B8),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: darkElevated,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(
      color: Color(0xFFF8FAFC),
      fontSize: 18,
      fontWeight: FontWeight.bold,
      fontFamily: 'Cairo',
    ),
    contentTextStyle: TextStyle(
      color: Color(0xFF94A3B8),
      fontSize: 14,
      fontFamily: 'Cairo',
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: darkDivider,
    thickness: 1,
    space: 1,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: darkElevated,
    disabledColor: darkDivider,
    selectedColor: brandPrimary.withValues(alpha: 0.25),
    secondarySelectedColor: brandPrimary,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    labelStyle: const TextStyle(color: Color(0xFFF8FAFC), fontSize: 13, fontFamily: 'Cairo'),
    secondaryLabelStyle: const TextStyle(color: brandPrimary, fontSize: 13, fontFamily: 'Cairo'),
    brightness: Brightness.dark,
    side: const BorderSide(color: darkDivider),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
    hintStyle: const TextStyle(color: Color(0xFF64748B)),
    prefixIconColor: brandPrimary,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: darkDivider),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: darkDivider),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: brandPrimary, width: 1.5),
    ),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Color(0xFFF8FAFC)),
    bodyMedium: TextStyle(color: Color(0xFFF8FAFC)),
    bodySmall: TextStyle(color: Color(0xFF94A3B8)),
    titleLarge: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.bold),
    titleMedium: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w600),
    titleSmall: TextStyle(color: Color(0xFF94A3B8)),
  ),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
    },
  ),
  colorScheme: const ColorScheme.dark(
    primary: brandPrimary,
    secondary: Color(0xFFFF7A59),
    surface: darkSurface,
    onPrimary: Colors.white,
    onSurface: Color(0xFFF8FAFC),
    onSurfaceVariant: Color(0xFF94A3B8),
    outline: darkDivider,
  ),
);
