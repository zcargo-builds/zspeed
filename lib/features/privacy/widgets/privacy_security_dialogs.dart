import 'package:flutter/material.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:z_speed/features/settings/widgets/settings_password_dialog.dart';

/// Static utility class for security-related dialogs:
/// Two-Factor Authentication, Change Password, Active Sessions.
class PrivacySecurityDialogs {
  PrivacySecurityDialogs._(); // prevent instantiation

  // ───────────────────────── Two-Factor Authentication ─────────────────────
  static void show2FA(
    BuildContext context, {
    required bool email2FA,
    required bool sms2FA,
    required void Function(bool email, bool sms) onSaved,
  }) {
    bool emailEnabled = email2FA;
    bool smsEnabled = sms2FA;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: isDark
                  ? const BorderSide(color: Color(0xFF2A2F40))
                  : BorderSide.none,
            ),
            title: Text(
              AppLocalizations.of(context)!.twofactorAuthentication,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!
                        .protectYourAccountWithAnExtraLayerOfSecurity,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF94A3B8) : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.email, color: Color(0xFFF35535), size: 20),
                    ),
                    title: Text(
                      AppLocalizations.of(context)!.emailVerification,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      AppLocalizations.of(context)!.receiveCodeViaEmail,
                      style: TextStyle(
                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                    trailing: Switch(
                      value: emailEnabled,
                      // ignore: deprecated_member_use
                      onChanged: (val) {
                        setState(() {
                          emailEnabled = val;
                        });
                      },
                      activeThumbColor: const Color(0xFFF35535),
                    ),
                    contentPadding: EdgeInsets.zero,
                    onTap: () {
                      setState(() {
                        emailEnabled = !emailEnabled;
                      });
                    },
                  ),
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.sms, color: Color(0xFFF35535), size: 20),
                    ),
                    title: Text(
                      AppLocalizations.of(context)!.smsVerification,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      AppLocalizations.of(context)!.receiveCodeViaSms,
                      style: TextStyle(
                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                    trailing: Switch(
                      value: smsEnabled,
                      // ignore: deprecated_member_use
                      onChanged: (val) {
                        setState(() {
                          smsEnabled = val;
                        });
                      },
                      activeThumbColor: const Color(0xFFF35535),
                    ),
                    contentPadding: EdgeInsets.zero,
                    onTap: () {
                      setState(() {
                        smsEnabled = !smsEnabled;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Divider(
                    color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Security Tips:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...[
                    AppLocalizations.of(context)!.enableAtLeastOne,
                    AppLocalizations.of(context)!.useEmailForPrimary,
                    AppLocalizations.of(context)!.smsIsGoodFor,
                  ].map(
                    (tip) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 15,
                            color: isDark ? const Color(0xFF10B981) : Colors.green.shade600,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              tip,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? const Color(0xFF94A3B8) : Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  AppLocalizations.of(context)!.cancel,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFFF35535),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  onSaved(emailEnabled, smsEnabled);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!
                            .twoFaSettingsUpdatedSuccessfully,
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF35535),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  AppLocalizations.of(context)!.saveSettings,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ───────────────────────── Change Password ──────────────────────────────
  static void showChangePassword(BuildContext context) {
    SettingsPasswordDialog.show(
      context: context,
      showSnackBar: (message, {color = Colors.green}) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message, style: const TextStyle(color: Colors.white)),
            backgroundColor: color,
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

  // ───────────────────────── Active Sessions ──────────────────────────────
  static void showActiveSessions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark
              ? const BorderSide(color: Color(0xFF2A2F40))
              : BorderSide.none,
        ),
        title: Text(
          AppLocalizations.of(context)!.activeSessions,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context)!.manageLoggedInDevices,
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey[700],
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              _buildSessionTile(
                context: context,
                icon: Icons.phone_iphone,
                device: 'iPhone 15 Pro',
                location: 'Cairo, Egypt',
                browser: 'App • iOS 17.2',
                lastActive: 'Active Now',
                isCurrent: true,
                isDark: isDark,
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              _buildSessionTile(
                context: context,
                icon: Icons.laptop_mac,
                device: 'MacBook Pro',
                location: 'Cairo, Egypt',
                browser: 'Chrome • macOS',
                lastActive: 'Yesterday, 14:30',
                isCurrent: false,
                isDark: isDark,
                onLogout: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.macbookProSessionLogged,
                      ),
                      backgroundColor: const Color(0xFFF35535),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              _buildSessionTile(
                context: context,
                icon: Icons.tablet,
                device: 'iPad Air',
                location: 'Paris, France',
                browser: 'Safari • iPadOS',
                lastActive: '3 days ago',
                isCurrent: false,
                isDark: isDark,
                onLogout: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.ipadAirSessionLogged,
                      ),
                      backgroundColor: const Color(0xFFF35535),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              _buildSessionTile(
                context: context,
                icon: Icons.phone_android,
                device: 'Samsung Galaxy',
                location: 'Tokyo, Japan',
                browser: 'Chrome • Android',
                lastActive: '1 week ago',
                isCurrent: false,
                isDark: isDark,
                onLogout: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!
                            .samsungGalaxySessionLogged,
                      ),
                      backgroundColor: const Color(0xFFF35535),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context)!.close,
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFFF35535),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    AppLocalizations.of(context)!.allOtherSessionsLogged,
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              AppLocalizations.of(context)!.logoutAllOthers,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildSessionTile({
    required BuildContext context,
    required IconData icon,
    required String device,
    required String location,
    required String browser,
    required String lastActive,
    required bool isCurrent,
    bool isDark = false,
    VoidCallback? onLogout,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFFF35535), size: 20),
      ),
      title: Text(
        device,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : Colors.black87,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            location,
            style: TextStyle(
              color: isDark ? const Color(0xFF94A3B8) : Colors.grey[700],
              fontSize: 13,
            ),
          ),
          Text(
            browser,
            style: TextStyle(
              color: isDark ? const Color(0xFF64748B) : Colors.grey[600],
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            AppLocalizations.of(context)!.lastActiveDate(lastActive),
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF64748B) : Colors.grey[500],
            ),
          ),
        ],
      ),
      trailing: isCurrent
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF14532D)
                    : Colors.green[50],
                borderRadius: BorderRadius.circular(6),
                border: isDark
                    ? Border.all(
                        color: const Color(0xFF22C55E).withValues(alpha: 0.3),
                        width: 0.8,
                      )
                    : null,
              ),
              child: Text(
                'Current',
                style: TextStyle(
                  color: isDark ? const Color(0xFF86EFAC) : Colors.green.shade700,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : IconButton(
              icon: const Icon(Icons.logout, color: Colors.red, size: 20),
              onPressed: onLogout,
            ),
      onTap: isCurrent ? null : onLogout,
    );
  }
}
