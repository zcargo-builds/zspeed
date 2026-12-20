import 'package:flutter/material.dart';
import 'package:z_speed/features/admin/model/admin_theme.dart';

/// A modern, branded spinner loader that supports dark and light modes,
/// with an elegant glowing card and center emblem, positioned perfectly in the middle.
class AppSpinnerLoader extends StatefulWidget {
  final String? message;
  final double size;
  final bool isCompact;
  final Color? color;
  final double? minHeight;

  const AppSpinnerLoader({
    super.key,
    this.message,
    this.size = 52,
    this.isCompact = false,
    this.color,
    this.minHeight,
  });

  @override
  State<AppSpinnerLoader> createState() => _AppSpinnerLoaderState();
}

class _AppSpinnerLoaderState extends State<AppSpinnerLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark || AdminTheme.isDark;
    final primary = widget.color ?? AdminTheme.primaryOrange;

    final cardBg = isDark ? const Color(0xFF181B26) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF2A2F40) : const Color(0xFFE2E8F0);
    final textColor =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4A5568);

    final spinnerWidget = Stack(
      alignment: Alignment.center,
      children: [
        // Background track ring
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: CircularProgressIndicator(
            value: 1.0,
            strokeWidth: 3.5,
            color: primary.withValues(alpha: isDark ? 0.15 : 0.1),
          ),
        ),
        // Active spinning ring
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: CircularProgressIndicator(
            strokeWidth: 3.5,
            strokeCap: StrokeCap.round,
            valueColor: AlwaysStoppedAnimation<Color>(primary),
          ),
        ),
        // Pulsing center brand icon
        ScaleTransition(
          scale: _pulseAnimation,
          child: Container(
            width: widget.size * 0.46,
            height: widget.size * 0.46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primary.withValues(alpha: isDark ? 0.22 : 0.12),
            ),
            child: Icon(
              Icons.bolt_rounded,
              size: widget.size * 0.32,
              color: primary,
            ),
          ),
        ),
      ],
    );

    if (widget.isCompact) {
      return Center(child: spinnerWidget);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double calculatedMinHeight;
        if (widget.minHeight != null) {
          calculatedMinHeight = widget.minHeight!;
        } else if (constraints.maxHeight.isFinite && constraints.maxHeight > 0) {
          calculatedMinHeight = constraints.maxHeight;
        } else {
          final screenHeight = MediaQuery.sizeOf(context).height;
          calculatedMinHeight =
              (screenHeight - 160).clamp(280.0, double.infinity);
        }

        return ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: calculatedMinHeight,
            minWidth: double.infinity,
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 26),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: borderColor, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  spinnerWidget,
                  if (widget.message != null && widget.message!.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      widget.message!,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                        letterSpacing: 0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

