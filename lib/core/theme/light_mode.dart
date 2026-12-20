import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

const Color lightBackground = Colors.white;
const Color lightSurface = Colors.white;
const Color lightCard = Color(0xFFF9FAFB);
const Color lightDivider = Color(0xFFE2E8F0);
const Color brandPrimary = Color(0xFFF35535);

ThemeData lightMode = ThemeData(
  brightness: Brightness.light,
  primaryColor: brandPrimary,
  scaffoldBackgroundColor: lightBackground,
  canvasColor: lightBackground,
  cardColor: lightCard,
  dividerColor: lightDivider,
  fontFamily: 'Cairo',
  appBarTheme: const AppBarTheme(
    backgroundColor: lightBackground,
    foregroundColor: Color(0xFF2D3748),
    elevation: 0,
    iconTheme: IconThemeData(color: Color(0xFF2D3748)),
  ),
  cardTheme: const CardThemeData(
    color: lightCard,
    elevation: 0,
    margin: EdgeInsets.zero,
  ),
  drawerTheme: const DrawerThemeData(
    backgroundColor: lightBackground,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: lightBackground,
    modalBackgroundColor: lightBackground,
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: lightBackground,
    selectedItemColor: brandPrimary,
    unselectedItemColor: Color(0xFF718096),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
  ),
  dividerTheme: const DividerThemeData(
    color: lightDivider,
    thickness: 1,
    space: 1,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.grey.shade100,
    disabledColor: Colors.grey.shade200,
    selectedColor: brandPrimary.withValues(alpha: 0.15),
    secondarySelectedColor: brandPrimary,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    labelStyle: const TextStyle(color: Color(0xFF2D3748), fontSize: 13, fontFamily: 'Cairo'),
    secondaryLabelStyle: const TextStyle(color: brandPrimary, fontSize: 13, fontFamily: 'Cairo'),
    brightness: Brightness.light,
    side: BorderSide(color: Colors.grey.shade300),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
  colorScheme: const ColorScheme.light(
    primary: brandPrimary,
    secondary: Color(0xFFFFEBE8),
    surface: lightSurface,
    onPrimary: Colors.white,
    onSurface: Color(0xFF2D3748),
    onSurfaceVariant: Color(0xFF718096),
    outline: lightDivider,
  ),
);
