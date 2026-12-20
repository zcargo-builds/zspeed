import 'package:flutter/material.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/core/localization/locale_cubit.dart';

class LanguageSelectorTile extends StatelessWidget {
  const LanguageSelectorTile({super.key});

  @override
  Widget build(BuildContext context) {
    final localeCubit = context.watch<LocaleCubit>();
    final isArabic = localeCubit.state.languageCode == 'ar';
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const brandOrange = Color(0xFFF35535);

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: brandOrange.withValues(alpha: isDark ? 0.2 : 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.language,
          color: brandOrange,
          size: 20,
        ),
      ),
      title: Text(
        AppLocalizations.of(context)!.changeLanguage,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        isArabic ? 'العربية' : 'English',
        style: TextStyle(
          fontSize: 12,
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
        ),
      ),
      trailing: Switch(
        value: isArabic,
        activeThumbColor: brandOrange,
        onChanged: (value) {
          final newLang = value ? 'ar' : 'en';
          context.read<LocaleCubit>().changeLanguage(newLang);
        },
      ),
    );
  }
}
