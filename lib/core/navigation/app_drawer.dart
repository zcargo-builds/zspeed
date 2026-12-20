import 'package:z_speed/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:z_speed/core/constants/page_identity.dart';
import 'package:z_speed/core/navigation/navigation_policy.dart';
import 'package:z_speed/features/auth/model/user_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/core/theme/theme_cubit.dart';
import 'package:z_speed/core/widgets/app_staggered_animator.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentUser,
    required this.selectedPageKey,
    required this.onPageSelected,
  });

  final AppUser currentUser;
  final String selectedPageKey;
  final ValueChanged<String> onPageSelected;

  Widget _buildDrawerItem(BuildContext context, String pageKey) {
    final iconColor = PageIdentity.getColorForKey(pageKey);
    final title = _getLocalizedPageTitle(context, pageKey);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: pageKey == selectedPageKey
            ? iconColor.withValues(alpha: isDark ? 0.2 : 0.08)
            : (isDark ? const Color(0xFF181B26) : Colors.white),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 2,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            PageIdentity.getIconForKey(pageKey),
            color: iconColor,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        onTap: () {
          Navigator.pop(context);
          onPageSelected(pageKey);
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allowedPages = NavigationPolicy.mainPageKeysFor(currentUser.type);
    final navItems = allowedPages
        .where((key) => key != PageIdentity.home && key != PageIdentity.logout)
        .toList();

    return Drawer(
      backgroundColor: Theme.of(context).cardColor,
      child: Column(
        children: [
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  const Color(0xFFF35535),
                  const Color(0xFFF35535).withValues(alpha: 0.8),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    currentUser.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    currentUser.type.name.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (var i = 0; i < navItems.length; i++)
                  AppStaggeredItemAnimator(
                    key: ValueKey('drawer_${navItems[i]}'),
                    index: i,
                    direction: SlideEntranceDirection.startToEnd,
                    staggerDelay: const Duration(milliseconds: 35),
                    slideOffset: 16.0,
                    child: _buildDrawerItem(context, navItems[i]),
                  ),
              ],
            ),
          ),
          AppStaggeredItemAnimator(
            key: const ValueKey('drawer_theme_toggle'),
            index: navItems.length,
            direction: SlideEntranceDirection.startToEnd,
            staggerDelay: const Duration(milliseconds: 35),
            slideOffset: 16.0,
            child: Builder(
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF181B26) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                        blurRadius: 2,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                        color: isDark ? const Color(0xFFFFB74D) : const Color(0xFFF35535),
                        size: 22,
                      ),
                    ),
                    title: Text(
                      AppLocalizations.of(context)!.appearance,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                    trailing: Text(
                      isDark
                          ? AppLocalizations.of(context)!.themeModeDark
                          : AppLocalizations.of(context)!.themeModeLight,
                      style: TextStyle(
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      context.read<ThemeCubit>().toggleTheme(context);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ),
          AppStaggeredItemAnimator(
            key: const ValueKey('drawer_logout'),
            index: navItems.length + 1,
            direction: SlideEntranceDirection.startToEnd,
            staggerDelay: const Duration(milliseconds: 35),
            slideOffset: 16.0,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.logout,
                    color: Colors.red,
                    size: 22,
                  ),
                ),
                title: Text(
                  AppLocalizations.of(context)!.drawerLogout,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
                trailing:
                    const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                onTap: () {
                  Navigator.pop(context);
                  context.read<AuthCubit>().logout();
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getLocalizedPageTitle(BuildContext context, String key) {
    switch (key) {
      case PageIdentity.profile:
        return AppLocalizations.of(context)!.drawerProfile;
      case PageIdentity.wallet:
        return AppLocalizations.of(context)!.drawerWallet;
      case PageIdentity.settings:
        return AppLocalizations.of(context)!.account;
      case PageIdentity.helpSupport:
        return AppLocalizations.of(context)!.drawerHelpSupport;
      case PageIdentity.logout:
        return AppLocalizations.of(context)!.drawerLogout;
      default:
        return PageIdentity.titleFromKey(key);
    }
  }
}
