import 'package:z_speed/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:z_speed/core/constants/app_constants.dart';

/// Static utility class for informational dialogs:
/// Privacy Policy, Terms of Service, Help & Support.
class PrivacyInfoDialogs {
  PrivacyInfoDialogs._(); // prevent instantiation

  // ───────────────────────── Privacy Policy ───────────────────────────────
  static void showPrivacyPolicy(BuildContext context) {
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
          AppLocalizations.of(context)!.privacyPolicy,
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
                'Last Updated: ${AppConstants.lastUpdated}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'We value your privacy and are committed to protecting your personal data. '
                'This privacy policy will inform you about how we look after your personal data '
                'when you visit our website and tell you about your privacy rights.',
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey[800],
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context)!.keyPoints,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              ...[
                AppLocalizations.of(context)!.weCollectOnlyNecessary,
                AppLocalizations.of(context)!.yourDataIsEncrypted,
                AppLocalizations.of(context)!.weNeverSellYour,
                AppLocalizations.of(context)!.youControlYourPrivacy,
              ].map(
                (point) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 15,
                        color: isDark
                            ? const Color(0xFF10B981)
                            : Colors.green.shade600,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          point,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : Colors.grey[800],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {},
                child: Text(
                  AppLocalizations.of(context)!.readFullPrivacyPolicy,
                  style: const TextStyle(color: Color(0xFFF35535)),
                ),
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
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFFF35535),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Terms of Service ─────────────────────────────
  static void showTermsOfService(BuildContext context) {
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
          AppLocalizations.of(context)!.termsOfService,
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
                'By using our service, you agree to our terms:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              ...[
                AppLocalizations.of(context)!.youMustBeAt,
                AppLocalizations.of(context)!.youAreResponsibleFor,
                AppLocalizations.of(context)!.weReserveTheRight,
                AppLocalizations.of(context)!.serviceMayBeInterrupted,
                AppLocalizations.of(context)!.pricesAndFeesMay,
              ].map(
                (term) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 6,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          term,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : Colors.grey[800],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {},
                child: Text(
                  AppLocalizations.of(context)!.readFullTerms,
                  style: const TextStyle(color: Color(0xFFF35535)),
                ),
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
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFFF35535),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Help & Support ───────────────────────────────
  static void showHelpSupport(BuildContext context) {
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
          AppLocalizations.of(context)!.helpSupport,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                  AppLocalizations.of(context)!.emailSupport,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  AppConstants.supportEmail,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                  ),
                ),
                onTap: () {},
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.phone, color: Color(0xFFF35535), size: 20),
                ),
                title: Text(
                  AppLocalizations.of(context)!.phoneSupport,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  AppConstants.supportPhone,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                  ),
                ),
                onTap: () {},
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.chat, color: Color(0xFFF35535), size: 20),
                ),
                title: Text(
                  AppLocalizations.of(context)!.liveChat,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  AppLocalizations.of(context)!.available9am5pmEst,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                  ),
                ),
                onTap: () {},
              ),
              Divider(
                color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF35535).withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.help_center, color: Color(0xFFF35535), size: 20),
                ),
                title: Text(
                  AppLocalizations.of(context)!.faq,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  AppLocalizations.of(context)!.frequentlyAskedQuestions,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                  ),
                ),
                onTap: () {},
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
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFFF35535),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
