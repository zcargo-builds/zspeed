import 'package:z_speed/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';

/// Static utility class for data-management dialogs:
/// Download Your Data, Delete Account.
class PrivacyDataDialogs {
  PrivacyDataDialogs._(); // prevent instantiation

  // ───────────────────────── Download Your Data ───────────────────────────
  static void showDownloadData(BuildContext context) {
    String selectedFormat = 'JSON';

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
              AppLocalizations.of(context)!.downloadYourData,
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
                        .yourDataWillBePreparedAndSentToYourEmail,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF94A3B8) : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    AppLocalizations.of(context)!.selectDataFormat,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _buildFormatOption(
                        context: context,
                        format: 'JSON',
                        selectedFormat: selectedFormat,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            selectedFormat = 'JSON';
                          });
                        },
                      ),
                      const SizedBox(width: 10),
                      _buildFormatOption(
                        context: context,
                        format: 'CSV',
                        selectedFormat: selectedFormat,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            selectedFormat = 'CSV';
                          });
                        },
                      ),
                      const SizedBox(width: 10),
                      _buildFormatOption(
                        context: context,
                        format: 'PDF',
                        selectedFormat: selectedFormat,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            selectedFormat = 'PDF';
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Text(
                    AppLocalizations.of(context)!.thisIncludes,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...[
                    AppLocalizations.of(context)!.accountInformation,
                    AppLocalizations.of(context)!.orderHistory,
                    AppLocalizations.of(context)!.paymentRecords,
                    AppLocalizations.of(context)!.restaurantSettings,
                    AppLocalizations.of(context)!.preferences,
                    AppLocalizations.of(context)!.activityLogs,
                  ].map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 16,
                            color: isDark
                                ? const Color(0xFF10B981)
                                : Colors.green.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item,
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : Colors.grey[800],
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF222636)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                      border: isDark
                          ? Border.all(color: const Color(0xFF2A2F40))
                          : null,
                    ),
                    child: Text(
                      'Note: Data preparation may take up to 24 hours. You will receive an email with download link.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey[700],
                        height: 1.4,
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
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFFF35535),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Data download requested in $selectedFormat format. You will receive an email shortly.',
                      ),
                      backgroundColor: const Color(0xFFF35535),
                      duration: const Duration(seconds: 3),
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
                  AppLocalizations.of(context)!.requestDownload,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _buildFormatOption({
    required BuildContext context,
    required String format,
    required String selectedFormat,
    required VoidCallback onTap,
    bool isDark = false,
  }) {
    final isSelected = selectedFormat == format;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFF35535)
                : (isDark ? const Color(0xFF222636) : Colors.grey[100]),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFFF35535)
                  : (isDark
                      ? const Color(0xFF2A2F40)
                      : Colors.grey[300]!),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              format,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFF94A3B8) : Colors.black87),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Delete Account ───────────────────────────────
  static void showDeleteAccount(BuildContext context) {
    final confirmController = TextEditingController();
    final authCubit = context.read<AuthCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark
              ? const BorderSide(color: Color(0xFF2A2F40))
              : BorderSide.none,
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(ctx)!.deleteAccount,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(ctx)!.areYouSureYou,
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.black87,
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3B1818) : Colors.red[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFEF4444).withValues(alpha: 0.3)
                        : Colors.red[200]!,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ This action cannot be undone!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFFFCA5A5) : Colors.red,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppLocalizations.of(ctx)!.thisWill,
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : Colors.red.shade900,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...[
                      AppLocalizations.of(ctx)!.permanentlyDeleteAllYour,
                      AppLocalizations.of(ctx)!.cancelAllPendingOrders,
                      AppLocalizations.of(ctx)!.removeYourRestaurantFrom,
                      AppLocalizations.of(ctx)!.deleteAllCustomerReviews,
                      AppLocalizations.of(ctx)!.removePaymentInformation,
                    ].map(
                      (msg) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ',
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : Colors.red.shade800,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                msg,
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFFFCA5A5)
                                      : Colors.red.shade800,
                                  fontSize: 12,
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
              const SizedBox(height: 15),
              Text(
                AppLocalizations.of(ctx)!.typeDeleteToConfirm,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmController,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF222636)
                      : Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF2A2F40)
                          : Colors.grey[300]!,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF2A2F40)
                          : Colors.grey[300]!,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  hintText: 'Type DELETE here',
                  hintStyle: TextStyle(
                    color: isDark
                        ? const Color(0xFF64748B)
                        : Colors.grey[400],
                  ),
                  prefixIcon: const Icon(Icons.warning, color: Colors.red),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Consider downloading your data first!',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF64748B) : Colors.grey,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppLocalizations.of(ctx)!.cancel,
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFFF35535),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (confirmController.text.toUpperCase() != 'DELETE') {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(AppLocalizations.of(ctx)!.pleaseTypeDeleteTo),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              Navigator.pop(ctx);
              final error = await authCubit.deleteAccount();
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error), backgroundColor: Colors.red),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              AppLocalizations.of(ctx)!.deleteAccount,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
