import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:z_speed/core/theme/theme_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeCubit', () {
    test('defaults to ThemeMode.system when no preference is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(prefs);

      expect(cubit.state, equals(ThemeMode.system));
      expect(cubit.isSystemMode, isTrue);
      expect(cubit.isDarkMode, isFalse);
      expect(cubit.isLightMode, isFalse);
    });

    test('loads saved theme mode from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({'selected_theme_mode': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(prefs);

      expect(cubit.state, equals(ThemeMode.dark));
      expect(cubit.isDarkMode, isTrue);
    });

    test('setThemeMode updates state and persists in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(prefs);

      await cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state, equals(ThemeMode.light));
      expect(cubit.isLightMode, isTrue);
      expect(prefs.getString('selected_theme_mode'), equals('light'));

      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state, equals(ThemeMode.dark));
      expect(cubit.isDarkMode, isTrue);
      expect(prefs.getString('selected_theme_mode'), equals('dark'));

      await cubit.setThemeMode(ThemeMode.system);
      expect(cubit.state, equals(ThemeMode.system));
      expect(cubit.isSystemMode, isTrue);
      expect(prefs.getString('selected_theme_mode'), equals('system'));
    });

    test('toggleTheme alternates between light and dark', () async {
      SharedPreferences.setMockInitialValues({'selected_theme_mode': 'light'});
      final prefs = await SharedPreferences.getInstance();
      final cubit = ThemeCubit(prefs);

      await cubit.toggleTheme();
      expect(cubit.state, equals(ThemeMode.dark));
      expect(cubit.isDarkMode, isTrue);

      await cubit.toggleTheme();
      expect(cubit.state, equals(ThemeMode.light));
      expect(cubit.isLightMode, isTrue);
    });
  });
}

