import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Data model representing a fully customizable broadcast startup/notification popup banner.
class BroadcastBannerData {
  final String id;
  final String title;
  final String body;
  final String? titleAr;
  final String? bodyAr;
  final String? imageUrl;
  final String targetScreen;
  final String? promoCode;
  final String? targetEntityId;

  /// Layout style:
  /// - `'full_image'`: Edge-to-edge full poster image (with optional floating promo/timer/CTA)
  /// - `'full_bleed_overlay'`: Full-size background image with gradient overlay + text, promo, timer & CTA
  /// - `'rich_card'`: Customizable card with header badge, body, image, promo code, timer & CTA
  final String bannerStyle;

  /// Dialog size preset: `'standard'` | `'tall'` | `'fullscreen'`
  final String bannerSize;

  /// Image fit mode: `'cover'` | `'contain'` | `'fill'`
  final String imageFit;

  /// Corner border radius (0 to 36)
  final double borderRadius;

  /// CTA Button settings
  final bool showCtaButton;
  final String? ctaText;
  final String? ctaTextAr;

  /// Promo code display settings
  final bool showPromoCode;
  final String? promoDiscountText;
  final String? promoDiscountTextAr;

  /// Countdown timer settings
  final bool showTimer;
  final DateTime? timerEndTime;
  final String? timerLabel;
  final String? timerLabelAr;
  final bool hideWhenExpired;

  /// Visual theme & color customization (hex strings like '#B71C1C')
  final String primaryColorHex;
  final String secondaryColorHex;
  final String accentColorHex;
  final String buttonColorHex;
  final String textColorHex;
  final bool showFestiveStripes;
  final String closeButtonPosition; // 'top_left' | 'top_right'

  const BroadcastBannerData({
    required this.id,
    this.title = '',
    this.body = '',
    this.titleAr,
    this.bodyAr,
    this.imageUrl,
    this.targetScreen = 'none',
    this.promoCode,
    this.targetEntityId,
    this.bannerStyle = 'full_image',
    this.bannerSize = 'standard',
    this.imageFit = 'cover',
    this.borderRadius = 24.0,
    this.showCtaButton = true,
    this.ctaText,
    this.ctaTextAr,
    this.showPromoCode = false,
    this.promoDiscountText,
    this.promoDiscountTextAr,
    this.showTimer = false,
    this.timerEndTime,
    this.timerLabel,
    this.timerLabelAr,
    this.hideWhenExpired = true,
    this.primaryColorHex = '#B71C1C',
    this.secondaryColorHex = '#880E0E',
    this.accentColorHex = '#FFC107',
    this.buttonColorHex = '#B71C1C',
    this.textColorHex = '#FFFFFF',
    this.showFestiveStripes = true,
    this.closeButtonPosition = 'top_left',
  });

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  bool get hasPromoCode =>
      showPromoCode && promoCode != null && promoCode!.trim().isNotEmpty;

  bool get hasActiveTimer => showTimer && timerEndTime != null;

  bool get isExpired =>
      showTimer &&
      timerEndTime != null &&
      DateTime.now().isAfter(timerEndTime!);

  Color get primaryColor =>
      _parseHexColor(primaryColorHex, const Color(0xFFB71C1C));
  Color get secondaryColor =>
      _parseHexColor(secondaryColorHex, const Color(0xFF880E0E));
  Color get accentColor =>
      _parseHexColor(accentColorHex, const Color(0xFFFFC107));
  Color get buttonColor =>
      _parseHexColor(buttonColorHex, const Color(0xFFB71C1C));
  Color get textColor => _parseHexColor(textColorHex, Colors.white);

  BoxFit get resolvedBoxFit {
    switch (imageFit) {
      case 'contain':
        return BoxFit.contain;
      case 'fill':
        return BoxFit.fill;
      case 'cover':
      default:
        return BoxFit.cover;
    }
  }

  static Color _parseHexColor(String? hex, Color fallback) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    var cleaned = hex.trim().replaceAll('#', '');
    if (cleaned.length == 6) {
      cleaned = 'FF$cleaned';
    }
    if (cleaned.length != 8) return fallback;
    final val = int.tryParse(cleaned, radix: 16);
    return val != null ? Color(val) : fallback;
  }

  factory BroadcastBannerData.fromMap(
    Map<String, dynamic> map, {
    String? fallbackId,
  }) {
    final nestedData = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : <String, dynamic>{};

    String? pickStr(String key) {
      final v = map[key] ?? nestedData[key];
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    bool pickBool(String key, bool defaultValue) {
      final v = map[key] ?? nestedData[key];
      if (v == null) return defaultValue;
      if (v is bool) return v;
      final s = v.toString().trim().toLowerCase();
      if (s == 'true' || s == '1') return true;
      if (s == 'false' || s == '0') return false;
      return defaultValue;
    }

    double pickDouble(String key, double defaultValue) {
      final v = map[key] ?? nestedData[key];
      if (v == null) return defaultValue;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString().trim()) ?? defaultValue;
    }

    final img = pickStr('imageUrl');
    final style =
        pickStr('bannerStyle') ??
        (img != null && img.isNotEmpty ? 'full_image' : 'rich_card');
    final code = pickStr('promoCode') ?? pickStr('code');

    DateTime? parsedTimerEnd;
    final timerEndRaw =
        pickStr('timerEndTime') ??
        pickStr('expiresAt') ??
        pickStr('validUntil');
    if (timerEndRaw != null) {
      final asMs = int.tryParse(timerEndRaw);
      if (asMs != null) {
        parsedTimerEnd = DateTime.fromMillisecondsSinceEpoch(asMs);
      } else {
        parsedTimerEnd = DateTime.tryParse(timerEndRaw);
      }
    }

    return BroadcastBannerData(
      id:
          pickStr('bannerId') ??
          fallbackId ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: pickStr('title') ?? '',
      body: pickStr('body') ?? '',
      titleAr: pickStr('titleAr'),
      bodyAr: pickStr('bodyAr'),
      imageUrl: img,
      targetScreen: pickStr('screen') ?? pickStr('targetScreen') ?? 'none',
      promoCode: code,
      targetEntityId: pickStr('targetEntityId'),
      bannerStyle: style,
      bannerSize: pickStr('bannerSize') ?? 'standard',
      imageFit: pickStr('imageFit') ?? 'cover',
      borderRadius: pickDouble('borderRadius', 24.0).clamp(0.0, 40.0),
      showCtaButton: pickBool('showCtaButton', style != 'full_image'),
      ctaText: pickStr('ctaText'),
      ctaTextAr: pickStr('ctaTextAr'),
      showPromoCode: pickBool('showPromoCode', code != null && code.isNotEmpty),
      promoDiscountText: pickStr('promoDiscountText'),
      promoDiscountTextAr: pickStr('promoDiscountTextAr'),
      showTimer: pickBool('showTimer', parsedTimerEnd != null),
      timerEndTime: parsedTimerEnd,
      timerLabel: pickStr('timerLabel'),
      timerLabelAr: pickStr('timerLabelAr'),
      hideWhenExpired: pickBool('hideWhenExpired', true),
      primaryColorHex: pickStr('primaryColorHex') ?? '#B71C1C',
      secondaryColorHex: pickStr('secondaryColorHex') ?? '#880E0E',
      accentColorHex: pickStr('accentColorHex') ?? '#FFC107',
      buttonColorHex: pickStr('buttonColorHex') ?? '#B71C1C',
      textColorHex: pickStr('textColorHex') ?? '#FFFFFF',
      showFestiveStripes: pickBool('showFestiveStripes', true),
      closeButtonPosition: pickStr('closeButtonPosition') ?? 'top_left',
    );
  }
}

/// A fully customizable promotional popup banner dialog displayed when the app
/// starts or when a broadcast banner notification is opened.
class BroadcastBannerDialog extends StatefulWidget {
  final BroadcastBannerData banner;
  final VoidCallback? onActionTap;
  final VoidCallback? onClose;

  const BroadcastBannerDialog({
    super.key,
    required this.banner,
    this.onActionTap,
    this.onClose,
  });

  static bool _isShowing = false;

  /// Shows the [BroadcastBannerDialog] as a modal overlay.
  static Future<void> show(
    BuildContext context, {
    required BroadcastBannerData banner,
    VoidCallback? onActionTap,
    VoidCallback? onClose,
  }) async {
    if (_isShowing) return;
    _isShowing = true;
    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'BroadcastBannerDialog',
        barrierColor: Colors.black.withValues(alpha: 0.68),
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (ctx, anim1, anim2) {
          return Center(
            child: BroadcastBannerDialog(
              banner: banner,
              onActionTap: onActionTap,
              onClose: onClose,
            ),
          );
        },
        transitionBuilder: (ctx, anim1, anim2, child) {
          final curved = CurvedAnimation(
            parent: anim1,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: anim1,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<BroadcastBannerDialog> createState() => _BroadcastBannerDialogState();
}

class _BroadcastBannerDialogState extends State<BroadcastBannerDialog> {
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _codeCopied = false;

  BroadcastBannerData get banner => widget.banner;

  @override
  void initState() {
    super.initState();
    _updateRemainingTime();
    if (banner.hasActiveTimer) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          _updateRemainingTime();
        }
      });
    }
  }

  void _updateRemainingTime() {
    final end = banner.timerEndTime;
    if (end == null) {
      setState(() => _remaining = Duration.zero);
      return;
    }
    final diff = end.difference(DateTime.now());
    setState(() {
      _remaining = diff.isNegative ? Duration.zero : diff;
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyPromoCode() async {
    final code = banner.promoCode?.trim();
    if (code == null || code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() => _codeCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _codeCopied = false);
      }
    });
  }

  void _triggerMainAction() {
    final code = banner.promoCode?.trim();
    if (code != null && code.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: code));
    }
    Navigator.of(context).pop();
    widget.onClose?.call();
    widget.onActionTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final screenSize = MediaQuery.of(context).size;

    double maxWidth;
    double maxHeight;
    switch (banner.bannerSize) {
      case 'fullscreen':
        maxWidth = (screenSize.width * 0.95).clamp(300.0, 520.0);
        maxHeight = (screenSize.height * 0.88).clamp(440.0, 820.0);
        break;
      case 'tall':
        maxWidth = (screenSize.width * 0.91).clamp(290.0, 440.0);
        maxHeight = (screenSize.height * 0.82).clamp(400.0, 720.0);
        break;
      case 'standard':
      default:
        maxWidth = (screenSize.width * 0.88).clamp(280.0, 400.0);
        maxHeight = (screenSize.height * 0.78).clamp(360.0, 640.0);
        break;
    }

    final radius = BorderRadius.circular(banner.borderRadius);
    final isTopRightClose = banner.closeButtonPosition == 'top_right';

    Widget mainContent;
    if (banner.hasImage && banner.bannerStyle == 'full_image') {
      mainContent = _buildFullImageContent(context, isAr, maxWidth, maxHeight);
    } else if (banner.hasImage && banner.bannerStyle == 'full_bleed_overlay') {
      mainContent = _buildFullBleedOverlayContent(
        context,
        isAr,
        maxWidth,
        maxHeight,
      );
    } else {
      mainContent = _buildRichCardContent(context, isAr, maxWidth, maxHeight);
    }

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.42),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                // ── Main Banner Content ──
                GestureDetector(onTap: _triggerMainAction, child: mainContent),

                // ── Close Button (X) ──
                Positioned(
                  top: 12,
                  left: isTopRightClose ? null : 12,
                  right: isTopRightClose ? 12 : null,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onClose?.call();
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Mode 1: Full-size image banner with optional floating Promo Code, Timer, and CTA button
  Widget _buildFullImageContent(
    BuildContext context,
    bool isAr,
    double maxWidth,
    double maxHeight,
  ) {
    final ctaLabel = _resolveCtaText(isAr);
    final hasBottomOverlays =
        banner.hasPromoCode || banner.hasActiveTimer || banner.showCtaButton;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: maxWidth,
          color: banner.primaryColor,
          child: CachedNetworkImage(
            imageUrl: banner.imageUrl!,
            width: maxWidth,
            height: banner.bannerSize == 'fullscreen' ? maxHeight : null,
            fit: banner.resolvedBoxFit,
            placeholder: (context, url) => Container(
              width: maxWidth,
              height: maxWidth * 1.25,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [banner.primaryColor, banner.secondaryColor],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
            errorWidget: (context, url, error) =>
                _buildRichCardContent(context, isAr, maxWidth, maxHeight),
          ),
        ),
        if (hasBottomOverlays)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 18),
              decoration: BoxDecoration(
                gradient: (banner.hasPromoCode || banner.hasActiveTimer)
                    ? LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0.82),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (banner.hasActiveTimer) ...[
                    _buildCountdownTimerWidget(isAr),
                    const SizedBox(height: 10),
                  ],
                  if (banner.hasPromoCode) ...[
                    _buildPromoCodeBadge(isAr),
                    const SizedBox(height: 12),
                  ],
                  if (banner.showCtaButton) _buildCtaPillButton(ctaLabel),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Mode 2: Full-size background image with gradient overlay + Title, Body, Timer, Promo Code & CTA
  Widget _buildFullBleedOverlayContent(
    BuildContext context,
    bool isAr,
    double maxWidth,
    double maxHeight,
  ) {
    final displayTitle = _resolveTitle(isAr);
    final displayBody = _resolveBody(isAr);
    final ctaLabel = _resolveCtaText(isAr);

    return SizedBox(
      width: maxWidth,
      height: maxHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: banner.imageUrl!,
            fit: banner.resolvedBoxFit,
            placeholder: (_, _) => Container(color: banner.primaryColor),
            errorWidget: (_, _, _) => Container(color: banner.primaryColor),
          ),
          // Gradient overlay for readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.25),
                  banner.primaryColor.withValues(alpha: 0.65),
                  banner.secondaryColor.withValues(alpha: 0.94),
                ],
                stops: const [0.0, 0.48, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (displayTitle.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: banner.accentColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      displayTitle,
                      textAlign: TextAlign.center,
                      textDirection: isAr
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(
                        color: banner.textColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                  ),
                if (displayBody.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    displayBody,
                    textAlign: TextAlign.center,
                    textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: banner.textColor.withValues(alpha: 0.95),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ],
                if (banner.hasActiveTimer) ...[
                  const SizedBox(height: 14),
                  _buildCountdownTimerWidget(isAr),
                ],
                if (banner.hasPromoCode) ...[
                  const SizedBox(height: 12),
                  _buildPromoCodeBadge(isAr),
                ],
                if (banner.showCtaButton) ...[
                  const SizedBox(height: 14),
                  _buildCtaPillButton(ctaLabel),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Mode 3: Rich customizable festive card with Title, Body, Image, Promo Code, Countdown Timer & CTA
  Widget _buildRichCardContent(
    BuildContext context,
    bool isAr,
    double maxWidth,
    double maxHeight,
  ) {
    final displayTitle = _resolveTitle(isAr);
    final displayBody = _resolveBody(isAr);
    final ctaLabel = _resolveCtaText(isAr);

    final imageHeight = banner.bannerSize == 'fullscreen'
        ? 250.0
        : (banner.bannerSize == 'tall' ? 215.0 : 185.0);

    return Container(
      width: maxWidth,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [banner.primaryColor, banner.secondaryColor],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (banner.showFestiveStripes)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 175,
              child: CustomPaint(
                painter: _FestiveStripesPainter(color: banner.accentColor),
              ),
            ),
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Title Badge
                if (displayTitle.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: banner.accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      displayTitle,
                      textAlign: TextAlign.center,
                      textDirection: isAr
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(
                        color: banner.textColor,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            offset: const Offset(0, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                    ),
                  ),

                if (displayBody.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    displayBody,
                    textAlign: TextAlign.center,
                    textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(
                      color: banner.textColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.42,
                    ),
                  ),
                ],

                if (banner.hasImage) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: banner.imageUrl!,
                      height: imageHeight,
                      width: double.infinity,
                      fit: banner.resolvedBoxFit,
                      errorWidget: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ] else if (!banner.hasPromoCode && !banner.hasActiveTimer) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.card_giftcard_rounded,
                      color: banner.accentColor,
                      size: 44,
                    ),
                  ),
                ],

                if (banner.hasActiveTimer) ...[
                  const SizedBox(height: 14),
                  _buildCountdownTimerWidget(isAr),
                ],

                if (banner.hasPromoCode) ...[
                  const SizedBox(height: 12),
                  _buildPromoCodeBadge(isAr),
                ],

                if (banner.showCtaButton) ...[
                  const SizedBox(height: 16),
                  _buildCtaPillButton(ctaLabel),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Interactive Promo Code Box with Discount Pill & One-Tap Copy Button
  Widget _buildPromoCodeBadge(bool isAr) {
    final code = banner.promoCode?.trim() ?? '';
    final discountLabel = isAr
        ? (banner.promoDiscountTextAr?.isNotEmpty == true
              ? banner.promoDiscountTextAr
              : banner.promoDiscountText)
        : (banner.promoDiscountText?.isNotEmpty == true
              ? banner.promoDiscountText
              : banner.promoDiscountTextAr);

    return GestureDetector(
      onTap: _copyPromoCode,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: banner.accentColor, width: 1.6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (discountLabel != null && discountLabel.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: banner.accentColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  discountLabel,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.confirmation_number_rounded,
                      color: banner.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    SelectableText(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _codeCopied
                        ? const Color(0xFF10B981)
                        : banner.accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _codeCopied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 15,
                        color: _codeCopied ? Colors.white : Colors.black87,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _codeCopied
                            ? (isAr ? 'تم النسخ!' : 'Copied!')
                            : (isAr ? 'نسخ الكود' : 'Copy Code'),
                        style: TextStyle(
                          color: _codeCopied ? Colors.white : Colors.black87,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Live Ticking Countdown Timer Widget
  Widget _buildCountdownTimerWidget(bool isAr) {
    final days = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24);
    final minutes = _remaining.inMinutes.remainder(60);
    final seconds = _remaining.inSeconds.remainder(60);
    final isExpired = _remaining.inSeconds <= 0;

    final headerLabel = isAr
        ? (banner.timerLabelAr?.isNotEmpty == true
              ? banner.timerLabelAr!
              : (banner.timerLabel ?? 'ينتهي العرض خلال'))
        : (banner.timerLabel?.isNotEmpty == true
              ? banner.timerLabel!
              : (banner.timerLabelAr ?? 'OFFER ENDS IN'));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.timer_outlined, color: banner.accentColor, size: 15),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  isExpired
                      ? (isAr ? 'انتهى العرض!' : 'OFFER EXPIRED')
                      : headerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: banner.accentColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (days > 0) ...[
                  _buildTimeUnitBox(
                    value: days.toString().padLeft(2, '0'),
                    unit: isAr ? 'يوم' : 'DAYS',
                  ),
                  _buildTimeColon(),
                ],
                _buildTimeUnitBox(
                  value: hours.toString().padLeft(2, '0'),
                  unit: isAr ? 'ساعة' : 'HRS',
                ),
                _buildTimeColon(),
                _buildTimeUnitBox(
                  value: minutes.toString().padLeft(2, '0'),
                  unit: isAr ? 'دقيقة' : 'MIN',
                ),
                _buildTimeColon(),
                _buildTimeUnitBox(
                  value: seconds.toString().padLeft(2, '0'),
                  unit: isAr ? 'ثانية' : 'SEC',
                  highlight: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeUnitBox({
    required String value,
    required String unit,
    bool highlight = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 50),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: highlight
            ? banner.accentColor.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight
              ? banner.accentColor
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: highlight ? banner.accentColor : Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              height: 1.05,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unit,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeColon() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        ':',
        style: TextStyle(
          color: banner.accentColor,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildCtaPillButton(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 11),
      decoration: BoxDecoration(
        color: banner.buttonColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  String _resolveTitle(bool isAr) {
    if (isAr) {
      if (banner.titleAr != null && banner.titleAr!.isNotEmpty) {
        return banner.titleAr!;
      }
      return banner.title.isNotEmpty ? banner.title : 'مبروك';
    } else {
      if (banner.title.isNotEmpty) {
        return banner.title;
      }
      return banner.titleAr ?? 'Special Offer!';
    }
  }

  String _resolveBody(bool isAr) {
    if (isAr) {
      if (banner.bodyAr != null && banner.bodyAr!.isNotEmpty) {
        return banner.bodyAr!;
      }
      return banner.body;
    } else {
      if (banner.body.isNotEmpty) {
        return banner.body;
      }
      return banner.bodyAr ?? '';
    }
  }

  String _resolveCtaText(bool isAr) {
    if (isAr) {
      if (banner.ctaTextAr != null && banner.ctaTextAr!.isNotEmpty) {
        return banner.ctaTextAr!;
      }
      return 'أطلب دلوقتي';
    } else {
      if (banner.ctaText != null && banner.ctaText!.isNotEmpty) {
        return banner.ctaText!;
      }
      return 'Order Now';
    }
  }
}

class _FestiveStripesPainter extends CustomPainter {
  final Color color;

  const _FestiveStripesPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, size.height * 0.45)
      ..lineTo(size.width, size.height * 0.15)
      ..lineTo(size.width, size.height * 0.38)
      ..lineTo(0, size.height * 0.68)
      ..close();

    final path2 = Path()
      ..moveTo(0, size.height * 0.78)
      ..lineTo(size.width, size.height * 0.48)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(0, size.height * 0.98)
      ..close();

    final path3 = Path()
      ..moveTo(size.width * 0.2, size.height)
      ..lineTo(size.width, size.height * 0.78)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path1, paint);
    canvas.drawPath(path2, paint);
    canvas.drawPath(path3, paint);
  }

  @override
  bool shouldRepaint(covariant _FestiveStripesPainter oldDelegate) =>
      oldDelegate.color != color;
}
