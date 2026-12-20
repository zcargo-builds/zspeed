import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:z_speed/components/broadcast_banner_dialog.dart';
import 'package:z_speed/core/services/media_upload_service.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:z_speed/features/admin/model/admin_theme.dart';
import 'package:z_speed/features/admin/cubit/admin_broadcast_cubit.dart';
import 'package:z_speed/features/admin/cubit/admin_broadcast_state.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:latlong2/latlong.dart';

class AdminBroadcastNotificationView extends StatefulWidget {
  const AdminBroadcastNotificationView({super.key});

  @override
  State<AdminBroadcastNotificationView> createState() =>
      _AdminBroadcastNotificationViewState();
}

class _AdminBroadcastNotificationViewState
    extends State<AdminBroadcastNotificationView> {
  final _formKey = GlobalKey<FormState>();

  // Configuration Controllers & State
  String _selectedAudience = 'all'; // all, customer, driver, vendor, admin
  bool _enableAreaFilter = false;
  final _areaController = TextEditingController();

  bool _enableRadiusFilter = false;
  double _radiusKm = 10.0;
  final _latController = TextEditingController(text: '30.0444');
  final _lngController = TextEditingController(text: '31.2357');

  final _titleEnController = TextEditingController();
  final _bodyEnController = TextEditingController();
  final _titleArController = TextEditingController();
  final _bodyArController = TextEditingController();
  final _imageUrlController = TextEditingController();

  String _targetScreen =
      'none'; // none, promo_code, vendor, category, custom_url
  final _promoCodeController = TextEditingController();
  final _entityIdController = TextEditingController();
  final _targetUserIdController = TextEditingController();

  bool _sendPush = true;
  bool _storeInApp = true;
  String _priority = 'high'; // high, normal
  String _sound = 'default'; // default, alert, silent

  // Startup Popup Banner State
  bool _showAsBanner = false;
  String _bannerStyle =
      'full_image'; // 'full_image' | 'full_bleed_overlay' | 'rich_card'
  String _bannerSize = 'standard'; // 'standard' | 'tall' | 'fullscreen'
  String _imageFit = 'cover'; // 'cover' | 'contain' | 'fill'
  double _borderRadius = 24.0;
  String _closeButtonPosition = 'top_left'; // 'top_left' | 'top_right'

  bool _showBannerCtaButton = false;
  bool _showBannerEveryLaunch = true;
  final _ctaTextEnController = TextEditingController(text: 'Order Now');
  final _ctaTextArController = TextEditingController(text: 'أطلب دلوقتي');

  // Banner Promo Code Badge State
  bool _showBannerPromoCode = false;
  final _promoDiscountEnController = TextEditingController(text: 'SAVE 20%');
  final _promoDiscountArController = TextEditingController(text: 'خصم 20%');

  // Banner Countdown Timer State
  bool _showBannerTimer = false;
  DateTime _timerEndTime = DateTime.now().add(const Duration(hours: 24));
  bool _hideBannerWhenExpired = true;
  final _timerLabelEnController = TextEditingController(text: 'OFFER ENDS IN');
  final _timerLabelArController = TextEditingController(
    text: 'ينتهي العرض خلال',
  );

  // Banner Theme & Color Customization State
  String _selectedThemePreset = 'festive_red';
  String _primaryColorHex = '#B71C1C';
  String _secondaryColorHex = '#880E0E';
  String _accentColorHex = '#FFC107';
  String _buttonColorHex = '#B71C1C';
  final String _textColorHex = '#FFFFFF';
  bool _showFestiveStripes = true;

  bool _isUploadingBannerImage = false;
  double _uploadProgress = 0.0;

  @override
  void dispose() {
    _areaController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _titleEnController.dispose();
    _bodyEnController.dispose();
    _titleArController.dispose();
    _bodyArController.dispose();
    _imageUrlController.dispose();
    _promoCodeController.dispose();
    _entityIdController.dispose();
    _targetUserIdController.dispose();
    _ctaTextEnController.dispose();
    _ctaTextArController.dispose();
    _promoDiscountEnController.dispose();
    _promoDiscountArController.dispose();
    _timerLabelEnController.dispose();
    _timerLabelArController.dispose();
    super.dispose();
  }

  void _applyBannerThemePreset(String preset) {
    setState(() {
      _selectedThemePreset = preset;
      switch (preset) {
        case 'zspeed_orange':
          _primaryColorHex = '#FF6B00';
          _secondaryColorHex = '#B84300';
          _accentColorHex = '#FFD54F';
          _buttonColorHex = '#FF6B00';
          break;
        case 'midnight_gold':
          _primaryColorHex = '#111827';
          _secondaryColorHex = '#1F2937';
          _accentColorHex = '#F59E0B';
          _buttonColorHex = '#D97706';
          break;
        case 'emerald_deal':
          _primaryColorHex = '#065F46';
          _secondaryColorHex = '#064E3B';
          _accentColorHex = '#34D399';
          _buttonColorHex = '#059669';
          break;
        case 'royal_purple':
          _primaryColorHex = '#4C1D95';
          _secondaryColorHex = '#2E1065';
          _accentColorHex = '#F472B6';
          _buttonColorHex = '#7C3AED';
          break;
        case 'festive_red':
        default:
          _primaryColorHex = '#B71C1C';
          _secondaryColorHex = '#880E0E';
          _accentColorHex = '#FFC107';
          _buttonColorHex = '#B71C1C';
          break;
      }
    });
  }

  Future<void> _pickBannerTimerEndDateTime() async {
    final now = DateTime.now();
    final initialDate = _timerEndTime.isAfter(now)
        ? _timerEndTime
        : now.add(const Duration(hours: 24));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _timerEndTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _applyTemplate(String type) {
    setState(() {
      if (type == 'promo') {
        _titleEnController.text = 'Special Discount Code Available! 🎁';
        _bodyEnController.text =
            'Use code SAVE20 at checkout for 20% off your next order!';
        _titleArController.text = 'خصم خاص متاح الآن! 🎁';
        _bodyArController.text =
            'استخدم كود الخصم SAVE20 عند الدفع للحصول على خصم 20%! ';
        _targetScreen = 'promo_code';
        _promoCodeController.text = 'SAVE20';
      } else if (type == 'update') {
        _titleEnController.text = 'App Update & Maintenance Notice 🛠️';
        _bodyEnController.text =
            'We are improving ZSpeed! Expect smooth performance and new features.';
        _titleArController.text = 'إشعار تحديث وتحسين الخدمات 🛠️';
        _bodyArController.text =
            'نقوم بتطوير تطبيق ZSpeed لتقديم أفضل تجربة وأسرع خدمة لك!';
        _targetScreen = 'none';
      } else if (type == 'sale') {
        _titleEnController.text = 'Flash Sale - Limited Time Only! 🔥';
        _bodyEnController.text =
            'Don\'t miss out on special deals from top vendors near you!';
        _titleArController.text = 'عروض وخصومات خاطفة لفترة محدودة! 🔥';
        _bodyArController.text =
            'لا تفوت أقوى العروض والتخفيضات من أحدث المطاعم والمتاجر بالقرب منك!';
        _targetScreen = 'category';
      } else if (type == 'area') {
        _enableAreaFilter = true;
        _areaController.text = 'Cairo';
        _titleEnController.text = 'Special Offer for Cairo Residents! 📍';
        _bodyEnController.text =
            'Enjoy free delivery on select restaurants in your area today!';
        _titleArController.text = 'عرض خاص وسريع لسكان القاهرة! 📍';
        _bodyArController.text =
            'استمتع بتوصيل مجاني على مجموعة مختارة من المطاعم والمتاجر اليوم!';
      } else if (type == 'banner') {
        _showAsBanner = true;
        _bannerStyle = _imageUrlController.text.trim().isNotEmpty
            ? 'full_image'
            : 'rich_card';
        _showBannerCtaButton = true;
        _showBannerPromoCode = false;
        _showBannerTimer = false;
        _applyBannerThemePreset('festive_red');
        _titleEnController.text = 'Congratulations! 🎉';
        _bodyEnController.text =
            'You now have 150 EGP in your wallet! Use up to 50 EGP per order. Place your first order now to enjoy the discount!';
        _titleArController.text = 'مبروك';
        _bodyArController.text =
            'انت دلوقتي عندك 150 جنيه في المحفظه تقدر تستخدمهم بحد اقصى 50 جنيه لكل اوردر سجل واطلب اول اوردر دلوقتي علشان تستفيد بالخصم';
        _ctaTextEnController.text = 'Order Now';
        _ctaTextArController.text = 'أطلب دلوقتي';
      } else if (type == 'banner_promo_timer') {
        _showAsBanner = true;
        _bannerStyle = _imageUrlController.text.trim().isNotEmpty
            ? 'full_bleed_overlay'
            : 'rich_card';
        _bannerSize = 'tall';
        _showBannerCtaButton = true;
        _showBannerPromoCode = true;
        _showBannerTimer = true;
        _timerEndTime = DateTime.now().add(const Duration(hours: 24));
        _targetScreen = 'promo_code';
        if (_promoCodeController.text.trim().isEmpty) {
          _promoCodeController.text = 'ZSPEED50';
        }
        _promoDiscountEnController.text = '50 EGP OFF';
        _promoDiscountArController.text = 'خصم 50 جنيه';
        _timerLabelEnController.text = 'LIMITED TIME FLASH DEAL';
        _timerLabelArController.text = 'ينتهي العرض الخاطف خلال';
        _applyBannerThemePreset('festive_red');
        _titleEnController.text = 'Flash Promo! 🔥';
        _bodyEnController.text =
            'Copy the promo code below before the countdown ends and get 50 EGP off your order right now!';
        _titleArController.text = 'عرض خاطف! 🔥';
        _bodyArController.text =
            'انسخ كود الخصم بالأسفل قبل انتهاء الوقت واستمتع بخصم 50 جنيه على طلبك الآن!';
        _ctaTextEnController.text = 'Order Now';
        _ctaTextArController.text = 'أطلب دلوقتي';
      }
    });
  }

  Future<void> _pickAndUploadBannerImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;

      setState(() {
        _isUploadingBannerImage = true;
        _uploadProgress = 0.05;
      });

      final uploadResult = await MediaUploadService().uploadXFile(
        picked,
        'cuisine_types/broadcast_banners',
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _uploadProgress = p;
            });
          }
        },
      );

      if (!mounted) return;
      setState(() {
        _imageUrlController.text = uploadResult.url;
        _isUploadingBannerImage = false;
        _showAsBanner = true;
        _bannerStyle = 'full_image';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Banner image uploaded successfully!'),
          backgroundColor: AdminTheme.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingBannerImage = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload image: $e'),
          backgroundColor: AdminTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _disableActiveStartupBanner() async {
    try {
      await FirebaseFirestore.instance
          .collection('sys_settings')
          .doc('app_settings')
          .set({
        'latestStartupBanner': {
          'active': false,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Active startup banner disabled.'),
          backgroundColor: AdminTheme.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error disabling banner: $e'),
          backgroundColor: AdminTheme.errorRed,
        ),
      );
    }
  }

  BroadcastBannerData _buildPreviewBannerData() {
    return BroadcastBannerData(
      id: 'preview_banner',
      title: _titleEnController.text.trim(),
      body: _bodyEnController.text.trim(),
      titleAr: _titleArController.text.trim(),
      bodyAr: _bodyArController.text.trim(),
      imageUrl: _imageUrlController.text.trim().isNotEmpty
          ? _imageUrlController.text.trim()
          : null,
      targetScreen: _targetScreen,
      promoCode: _promoCodeController.text.trim(),
      targetEntityId: _entityIdController.text.trim(),
      bannerStyle: _bannerStyle,
      bannerSize: _bannerSize,
      imageFit: _imageFit,
      borderRadius: _borderRadius,
      showCtaButton: _showBannerCtaButton,
      ctaText: _ctaTextEnController.text.trim(),
      ctaTextAr: _ctaTextArController.text.trim(),
      showPromoCode: _showBannerPromoCode,
      promoDiscountText: _promoDiscountEnController.text.trim(),
      promoDiscountTextAr: _promoDiscountArController.text.trim(),
      showTimer: _showBannerTimer,
      timerEndTime: _showBannerTimer ? _timerEndTime : null,
      timerLabel: _timerLabelEnController.text.trim(),
      timerLabelAr: _timerLabelArController.text.trim(),
      hideWhenExpired: _hideBannerWhenExpired,
      primaryColorHex: _primaryColorHex,
      secondaryColorHex: _secondaryColorHex,
      accentColorHex: _accentColorHex,
      buttonColorHex: _buttonColorHex,
      textColorHex: _textColorHex,
      showFestiveStripes: _showFestiveStripes,
      closeButtonPosition: _closeButtonPosition,
    );
  }

  Future<void> _pickLocationFromMap() async {
    final double? currentLat = double.tryParse(_latController.text);
    final double? currentLng = double.tryParse(_lngController.text);

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => MapLocationPicker(
          showRadiusPicker: true,
          initialRadiusKm: _radiusKm,
          initialLocation: (currentLat != null && currentLng != null)
              ? LatLng(currentLat, currentLng)
              : null,
          initialAddress: _areaController.text.isNotEmpty
              ? _areaController.text
              : null,
        ),
      ),
    );

    if (result != null) {
      final double? lat = result['lat'] as double?;
      final double? lng = result['lng'] as double?;
      final double? rad = (result['radiusKm'] as num?)?.toDouble();
      final String? address = result['address'] as String?;

      setState(() {
        _enableAreaFilter = true;
        _enableRadiusFilter = true;
        if (rad != null && rad > 0) {
          _radiusKm = rad;
        }
        if (lat != null && lng != null) {
          _latController.text = lat.toStringAsFixed(6);
          _lngController.text = lng.toStringAsFixed(6);
        }
        if (address != null && address.isNotEmpty) {
          _areaController.text = address;
        }
      });
    }
  }

  void _submitBroadcast() {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.campaign, color: AdminTheme.primaryOrange, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(l10n.confirmBroadcastTitle)),
          ],
        ),
        content: Text(l10n.confirmBroadcastBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              MaterialLocalizations.of(context).cancelButtonLabel,
              style: TextStyle(color: AdminTheme.textMedium),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.primaryOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: Text(l10n.sendBroadcastButton),
            onPressed: () {
              Navigator.pop(dialogCtx);
              final bannerId =
                  'banner_${DateTime.now().millisecondsSinceEpoch}';
              final customData = <String, String>{
                if (_showAsBanner) 'showAsBanner': 'true',
                if (_showAsBanner) 'bannerId': bannerId,
                if (_showAsBanner) 'bannerStyle': _bannerStyle,
                if (_showAsBanner) 'bannerSize': _bannerSize,
                if (_showAsBanner) 'imageFit': _imageFit,
                if (_showAsBanner) 'borderRadius': _borderRadius.toString(),
                if (_showAsBanner)
                  'closeButtonPosition': _closeButtonPosition,
                if (_showAsBanner)
                  'showCtaButton': _showBannerCtaButton.toString(),
                if (_showAsBanner)
                  'showEveryLaunch': _showBannerEveryLaunch.toString(),
                if (_showAsBanner &&
                    _ctaTextEnController.text.trim().isNotEmpty)
                  'ctaText': _ctaTextEnController.text.trim(),
                if (_showAsBanner &&
                    _ctaTextArController.text.trim().isNotEmpty)
                  'ctaTextAr': _ctaTextArController.text.trim(),
                if (_showAsBanner)
                  'showPromoCode': _showBannerPromoCode.toString(),
                if (_showAsBanner &&
                    _promoDiscountEnController.text.trim().isNotEmpty)
                  'promoDiscountText': _promoDiscountEnController.text.trim(),
                if (_showAsBanner &&
                    _promoDiscountArController.text.trim().isNotEmpty)
                  'promoDiscountTextAr': _promoDiscountArController.text.trim(),
                if (_showAsBanner) 'showTimer': _showBannerTimer.toString(),
                if (_showAsBanner && _showBannerTimer)
                  'timerEndTime': _timerEndTime.toIso8601String(),
                if (_showAsBanner &&
                    _timerLabelEnController.text.trim().isNotEmpty)
                  'timerLabel': _timerLabelEnController.text.trim(),
                if (_showAsBanner &&
                    _timerLabelArController.text.trim().isNotEmpty)
                  'timerLabelAr': _timerLabelArController.text.trim(),
                if (_showAsBanner)
                  'hideWhenExpired': _hideBannerWhenExpired.toString(),
                if (_showAsBanner) 'primaryColorHex': _primaryColorHex,
                if (_showAsBanner) 'secondaryColorHex': _secondaryColorHex,
                if (_showAsBanner) 'accentColorHex': _accentColorHex,
                if (_showAsBanner) 'buttonColorHex': _buttonColorHex,
                if (_showAsBanner) 'textColorHex': _textColorHex,
                if (_showAsBanner)
                  'showFestiveStripes': _showFestiveStripes.toString(),
                if (_imageUrlController.text.trim().isNotEmpty)
                  'imageUrl': _imageUrlController.text.trim(),
                if (_titleArController.text.trim().isNotEmpty)
                  'titleAr': _titleArController.text.trim(),
                if (_bodyArController.text.trim().isNotEmpty)
                  'bodyAr': _bodyArController.text.trim(),
              };

              context.read<AdminBroadcastCubit>().sendBroadcast(
                targetAudience: _selectedAudience,
                targetUserId: _selectedAudience == 'specific_user'
                    ? _targetUserIdController.text.trim()
                    : null,
                targetArea: _enableAreaFilter
                    ? _areaController.text.trim()
                    : null,
                centerLat: _enableRadiusFilter
                    ? double.tryParse(_latController.text)
                    : null,
                centerLng: _enableRadiusFilter
                    ? double.tryParse(_lngController.text)
                    : null,
                radiusKm: _enableRadiusFilter ? _radiusKm : null,
                title: _titleEnController.text.trim(),
                body: _bodyEnController.text.trim(),
                titleAr: _titleArController.text.trim(),
                bodyAr: _bodyArController.text.trim(),
                imageUrl: _imageUrlController.text.trim(),
                targetScreen: _targetScreen,
                promoCode: _promoCodeController.text.trim(),
                targetEntityId: _entityIdController.text.trim(),
                sendPush: _sendPush,
                storeInApp: _showAsBanner ? true : _storeInApp,
                priority: _priority,
                sound: _sound,
                customData: customData.isNotEmpty ? customData : null,
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return BlocConsumer<AdminBroadcastCubit, AdminBroadcastState>(
      listener: (context, state) {
        if (state is AdminBroadcastSuccess) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: AdminTheme.successGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.broadcastSuccessTitle)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.people, color: AdminTheme.infoBlue),
                    title: Text(
                      l10n.targetedUsersCount(
                        state.targetedUsersCount.toString(),
                      ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.notifications_active,
                      color: AdminTheme.primaryOrange,
                    ),
                    title: Text(
                      l10n.pushDeliveredCount(state.pushSentCount.toString()),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.inbox, color: Colors.teal),
                    title: Text(
                      l10n.inAppSavedCount(state.inAppStoredCount.toString()),
                    ),
                  ),
                  if (state.pushFailedCount > 0)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.error, color: AdminTheme.errorRed),
                      title: Text(
                        l10n.pushFailedCount(state.pushFailedCount.toString()),
                      ),
                    ),
                ],
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.primaryOrange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.read<AdminBroadcastCubit>().reset();
                  },
                  child: Text(MaterialLocalizations.of(context).okButtonLabel),
                ),
              ],
            ),
          );
        } else if (state is AdminBroadcastFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.errorMessage}'),
              backgroundColor: AdminTheme.errorRed,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is AdminBroadcastLoading;
        final isAr = Localizations.localeOf(context).languageCode == 'ar';

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 650;

            return SingleChildScrollView(
              padding: EdgeInsets.all(isMobile ? 14.0 : 24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Banner Card with Z_Speed Brand Gradient
                    Container(
                      padding: EdgeInsets.all(isMobile ? 16 : 22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AdminTheme.primaryOrange,
                            AdminTheme.primaryDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AdminTheme.primaryOrange.withValues(
                              alpha: 0.25,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.broadcastTabTitle,
                                  style:
                                      (isMobile
                                              ? theme.textTheme.titleLarge
                                              : theme.textTheme.headlineSmall)
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.broadcastTabSubtitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Quick Templates Header
                    Text(
                      l10n.presetTemplates,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AdminTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildTemplateChip(
                            icon: Icons.local_offer_rounded,
                            label: l10n.templatePromoCode,
                            onTap: () => _applyTemplate('promo'),
                          ),
                          const SizedBox(width: 8),
                          _buildTemplateChip(
                            icon: Icons.build_circle_rounded,
                            label: l10n.templateSystemUpdate,
                            onTap: () => _applyTemplate('update'),
                          ),
                          const SizedBox(width: 8),
                          _buildTemplateChip(
                            icon: Icons.flash_on_rounded,
                            label: l10n.templateFlashSale,
                            onTap: () => _applyTemplate('sale'),
                          ),
                          const SizedBox(width: 8),
                          _buildTemplateChip(
                            icon: Icons.location_on_rounded,
                            label: l10n.templateAreaAlert,
                            onTap: () => _applyTemplate('area'),
                          ),
                          const SizedBox(width: 8),
                          _buildTemplateChip(
                            icon: Icons.celebration_rounded,
                            label: isAr
                                ? 'بانر ترحيبي منبثق (مبروك)'
                                : 'Startup Promo Banner',
                            onTap: () => _applyTemplate('banner'),
                          ),
                          const SizedBox(width: 8),
                          _buildTemplateChip(
                            icon: Icons.timer_rounded,
                            label: isAr
                                ? 'بانر كود خصم + عداد تنازلي'
                                : 'Promo Code + Timer Banner',
                            onTap: () => _applyTemplate('banner_promo_timer'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Section 1: Target Audience (Responsive Wrap instead of SegmentedButton)
                    _buildCardSection(
                      title: l10n.targetAudienceLabel,
                      icon: Icons.groups_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildAudienceChip(
                                value: 'all',
                                label: l10n.targetAllUsers,
                                icon: Icons.public,
                              ),
                              _buildAudienceChip(
                                value: 'customer',
                                label: l10n.targetCustomers,
                                icon: Icons.person_outline,
                              ),
                              _buildAudienceChip(
                                value: 'driver',
                                label: l10n.targetDrivers,
                                icon: Icons.directions_car_outlined,
                              ),
                              _buildAudienceChip(
                                value: 'vendor',
                                label: l10n.targetVendors,
                                icon: Icons.store_outlined,
                              ),
                              _buildAudienceChip(
                                value: 'admin',
                                label: l10n.targetAdmins,
                                icon: Icons.shield_outlined,
                              ),
                              _buildAudienceChip(
                                value: 'specific_user',
                                label: l10n.audienceSpecificUser,
                                icon: Icons.person_search_rounded,
                              ),
                            ],
                          ),
                          if (_selectedAudience == 'specific_user') ...[
                            const SizedBox(height: 14),
                            _UserSearchDropdownInput(
                              selectedUserId: _targetUserIdController.text,
                              onChanged: (user) {
                                setState(() {
                                  _targetUserIdController.text = user?.id ?? '';
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Section 2: Location & Area Filter
                    _buildCardSection(
                      title: l10n.locationAreaLabel,
                      icon: Icons.map_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              l10n.specificArea,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              _enableAreaFilter
                                  ? (isAr
                                        ? 'تم تفعيل التغطية الجغرافية المستهدفة'
                                        : 'Targeted geo-radius coverage enabled')
                                  : l10n.allLocations,
                              style: TextStyle(
                                color: _enableAreaFilter
                                    ? AdminTheme.primaryOrange
                                    : AdminTheme.textMedium,
                                fontSize: 13,
                              ),
                            ),
                            activeThumbColor: AdminTheme.primaryOrange,
                            value: _enableAreaFilter,
                            onChanged: (val) {
                              setState(() {
                                _enableAreaFilter = val;
                                _enableRadiusFilter = val;
                              });
                            },
                          ),
                          if (_enableAreaFilter) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AdminTheme.primaryOrange.withValues(
                                  alpha: 0.04,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AdminTheme.primaryOrange.withValues(
                                    alpha: 0.2,
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AdminTheme.primaryOrange
                                              .withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.location_on_rounded,
                                          color: AdminTheme.primaryOrange,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _areaController.text.isNotEmpty
                                                  ? _areaController.text
                                                  : (isAr
                                                        ? 'لم يتم تحديد موقع بعد'
                                                        : 'No Location Selected Yet'),
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: AdminTheme.textDark,
                                                fontSize: 16,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '(${double.tryParse(_latController.text)?.toStringAsFixed(4) ?? '30.0444'}, ${double.tryParse(_lngController.text)?.toStringAsFixed(4) ?? '31.2357'})',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AdminTheme.textMedium,
                                                fontFamily: 'monospace',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AdminTheme.primaryOrange,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          isAr
                                              ? '${_radiusKm.toStringAsFixed(0)} كم'
                                              : '${_radiusKm.toStringAsFixed(0)} km',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            AdminTheme.primaryOrange,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      icon: const Icon(
                                        Icons.map_rounded,
                                        size: 20,
                                      ),
                                      label: Text(
                                        l10n.selectTargetAreaMap,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      onPressed: _pickLocationFromMap,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Section 3: Notification Content (Bilingual)
                    _buildCardSection(
                      title: l10n.notificationContent,
                      icon: Icons.article_outlined,
                      child: Column(
                        children: [
                          _buildResponsiveRow(
                            isMobile: isMobile,
                            first: TextFormField(
                              controller: _titleEnController,
                              validator: (val) => val == null || val.isEmpty
                                  ? 'English title is required'
                                  : null,
                              decoration: InputDecoration(
                                labelText: l10n.notificationTitleEn,
                                prefixIcon: const Icon(Icons.language),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            second: TextFormField(
                              controller: _titleArController,
                              textDirection: TextDirection.rtl,
                              decoration: InputDecoration(
                                labelText: l10n.notificationTitleAr,
                                prefixIcon: const Icon(Icons.translate),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildResponsiveRow(
                            isMobile: isMobile,
                            first: TextFormField(
                              controller: _bodyEnController,
                              maxLines: 3,
                              validator: (val) => val == null || val.isEmpty
                                  ? 'English message body is required'
                                  : null,
                              decoration: InputDecoration(
                                labelText: l10n.notificationBodyEn,
                                alignLabelWithHint: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            second: TextFormField(
                              controller: _bodyArController,
                              maxLines: 3,
                              textDirection: TextDirection.rtl,
                              decoration: InputDecoration(
                                labelText: l10n.notificationBodyAr,
                                alignLabelWithHint: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _imageUrlController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: l10n.imageUrlLabel,
                                    prefixIcon: const Icon(Icons.image_outlined),
                                    suffixIcon: _imageUrlController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear, size: 18),
                                            onPressed: () {
                                              setState(() {
                                                _imageUrlController.clear();
                                              });
                                            },
                                          )
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                height: 56,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AdminTheme.primaryOrange,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _isUploadingBannerImage
                                      ? null
                                      : _pickAndUploadBannerImage,
                                  icon: _isUploadingBannerImage
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.upload_file_rounded),
                                  label: Text(
                                    isAr ? 'رفع صورة البانر' : 'Upload Banner',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_isUploadingBannerImage) ...[
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              value: _uploadProgress,
                              backgroundColor: AdminTheme.borderColor,
                              color: AdminTheme.primaryOrange,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ],
                          if (_imageUrlController.text.trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                alignment: Alignment.topRight,
                                children: [
                                  CachedNetworkImage(
                                    imageUrl: _imageUrlController.text.trim(),
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.contain,
                                    placeholder: (_, _) => Container(
                                      height: 180,
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    ),
                                    errorWidget: (_, _, _) => Container(
                                      height: 80,
                                      color: Colors.grey.shade100,
                                      alignment: Alignment.center,
                                      child: const Text('Invalid image URL'),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: CircleAvatar(
                                      radius: 16,
                                      backgroundColor: Colors.black54,
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _imageUrlController.clear();
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Section 4: Target Screen & Payload
                    _buildCardSection(
                      title: l10n.targetScreenLabel,
                      icon: Icons.touch_app_outlined,
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: _targetScreen,
                            decoration: InputDecoration(
                              labelText: l10n.targetScreenLabel,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: [
                              DropdownMenuItem(
                                value: 'none',
                                child: Text(l10n.screenNone),
                              ),
                              DropdownMenuItem(
                                value: 'promo_code',
                                child: Text(l10n.screenPromo),
                              ),
                              DropdownMenuItem(
                                value: 'vendor',
                                child: Text(l10n.screenVendor),
                              ),
                              DropdownMenuItem(
                                value: 'category',
                                child: Text(l10n.screenCategory),
                              ),
                              DropdownMenuItem(
                                value: 'custom_url',
                                child: Text(l10n.screenCustomUrl),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _targetScreen = val;
                                });
                              }
                            },
                          ),
                          if (_targetScreen == 'promo_code') ...[
                            const SizedBox(height: 16),
                            _PromoCodeSearchDropdownInput(
                              selectedCode: _promoCodeController.text,
                              onChanged: (code) {
                                setState(() {
                                  _promoCodeController.text = code ?? '';
                                });
                              },
                            ),
                          ],
                          if (_targetScreen == 'vendor') ...[
                            const SizedBox(height: 16),
                            _VendorSearchDropdownInput(
                              selectedVendorId: _entityIdController.text,
                              onChanged: (vendor) {
                                setState(() {
                                  _entityIdController.text = vendor?.id ?? '';
                                });
                              },
                            ),
                          ] else if (_targetScreen == 'category' ||
                              _targetScreen == 'custom_url') ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _entityIdController,
                              decoration: InputDecoration(
                                labelText: _targetScreen == 'category'
                                    ? 'Category Name / ID'
                                    : l10n.targetEntityIdLabel,
                                prefixIcon: const Icon(Icons.link),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Section 4.5: Startup Popup Banner Configuration
                    _buildCardSection(
                      title: isAr
                          ? 'البانر المنبثق عند فتح التطبيق (Startup Banner)'
                          : 'Startup Popup Banner (On App Launch)',
                      icon: Icons.amp_stories_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              isAr
                                  ? 'عرض كبانر منبثق عند تشغيل التطبيق ومع الإشعار'
                                  : 'Show as Popup Banner When App Starts & With Notification',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              isAr
                                  ? 'يظهر بانر ترويجي كبير بواجهة التطبيق فور فتح المستخدم للتطبيق'
                                  : 'Displays a full promotional popup banner modal over the home screen on app start',
                              style: TextStyle(
                                color: _showAsBanner
                                    ? AdminTheme.primaryOrange
                                    : AdminTheme.textMedium,
                                fontSize: 13,
                              ),
                            ),
                            activeThumbColor: AdminTheme.primaryOrange,
                            value: _showAsBanner,
                            onChanged: (val) {
                              setState(() {
                                _showAsBanner = val;
                                if (val) {
                                  _storeInApp = true;
                                  if (_imageUrlController.text.trim().isEmpty) {
                                    _bannerStyle = 'rich_card';
                                    _showBannerCtaButton = true;
                                  }
                                }
                              });
                            },
                          ),

                          // Active Startup Banner Status in Firestore
                          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('sys_settings')
                                .doc('app_settings')
                                .snapshots(),
                            builder: (context, snapshot) {
                              final data = snapshot.data?.data();
                              final activeBanner =
                                  data?['latestStartupBanner']
                                      as Map<String, dynamic>?;
                              final isActive =
                                  activeBanner?['active'] == true;
                              if (!isActive) return const SizedBox.shrink();

                              final activeTitle = isAr
                                  ? (activeBanner?['titleAr'] ??
                                      activeBanner?['title'] ??
                                      '')
                                  : (activeBanner?['title'] ?? '');

                              return Container(
                                margin: const EdgeInsets.only(top: 8, bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminTheme.successGreen.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AdminTheme.successGreen.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AdminTheme.successGreen,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        isAr
                                            ? 'يوجد بانر نشط حالياً عند فتح التطبيق: "$activeTitle"'
                                            : 'Active startup banner currently live: "$activeTitle"',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AdminTheme.textDark,
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: AdminTheme.errorRed,
                                      ),
                                      onPressed: _disableActiveStartupBanner,
                                      icon: const Icon(
                                        Icons.stop_circle_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isAr ? 'إيقاف البانر' : 'Disable',
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          if (_showAsBanner) ...[
                            const Divider(height: 24),

                            // ── 1. Layout & Image Sizing ──
                            Text(
                              isAr
                                  ? '1. تصميم البانر وحجم الصورة (Layout & Image Sizing)'
                                  : '1. Banner Layout & Full-Size Image Options',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AdminTheme.textDark,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                ChoiceChip(
                                  avatar: Icon(
                                    Icons.photo_size_select_actual_rounded,
                                    size: 16,
                                    color: _bannerStyle == 'full_image'
                                        ? Colors.white
                                        : AdminTheme.primaryOrange,
                                  ),
                                  label: Text(
                                    isAr
                                        ? 'صورة كاملة كبانر (Full Poster Image)'
                                        : 'Full Poster Image',
                                  ),
                                  selected: _bannerStyle == 'full_image',
                                  selectedColor: AdminTheme.primaryOrange,
                                  labelStyle: TextStyle(
                                    color: _bannerStyle == 'full_image'
                                        ? Colors.white
                                        : AdminTheme.textDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (sel) {
                                    if (sel) {
                                      setState(
                                        () => _bannerStyle = 'full_image',
                                      );
                                    }
                                  },
                                ),
                                ChoiceChip(
                                  avatar: Icon(
                                    Icons.gradient_rounded,
                                    size: 16,
                                    color: _bannerStyle == 'full_bleed_overlay'
                                        ? Colors.white
                                        : AdminTheme.primaryOrange,
                                  ),
                                  label: Text(
                                    isAr
                                        ? 'صورة خلفية كاملة + نصوص (Full-Bleed Overlay)'
                                        : 'Full-Size Image + Text Overlay',
                                  ),
                                  selected:
                                      _bannerStyle == 'full_bleed_overlay',
                                  selectedColor: AdminTheme.primaryOrange,
                                  labelStyle: TextStyle(
                                    color:
                                        _bannerStyle == 'full_bleed_overlay'
                                        ? Colors.white
                                        : AdminTheme.textDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (sel) {
                                    if (sel) {
                                      setState(() {
                                        _bannerStyle = 'full_bleed_overlay';
                                        _showBannerCtaButton = true;
                                      });
                                    }
                                  },
                                ),
                                ChoiceChip(
                                  avatar: Icon(
                                    Icons.celebration_rounded,
                                    size: 16,
                                    color: _bannerStyle == 'rich_card'
                                        ? Colors.white
                                        : AdminTheme.primaryOrange,
                                  ),
                                  label: Text(
                                    isAr
                                        ? 'بطاقة ترويجية مخصصة (Festive Card)'
                                        : 'Festive Card (Text + Image)',
                                  ),
                                  selected: _bannerStyle == 'rich_card',
                                  selectedColor: AdminTheme.primaryOrange,
                                  labelStyle: TextStyle(
                                    color: _bannerStyle == 'rich_card'
                                        ? Colors.white
                                        : AdminTheme.textDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (sel) {
                                    if (sel) {
                                      setState(() {
                                        _bannerStyle = 'rich_card';
                                        _showBannerCtaButton = true;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildResponsiveRow(
                              isMobile: isMobile,
                              first: DropdownButtonFormField<String>(
                                initialValue: _bannerSize,
                                decoration: InputDecoration(
                                  labelText: isAr
                                      ? 'حجم نافذة البانر (Popup Size)'
                                      : 'Popup Banner Size',
                                  prefixIcon: const Icon(
                                    Icons.aspect_ratio_rounded,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'standard',
                                    child: Text(
                                      isAr
                                          ? 'قياسي متوسط (Standard Popup)'
                                          : 'Standard Popup',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'tall',
                                    child: Text(
                                      isAr
                                          ? 'بوستر طويل (Tall Poster)'
                                          : 'Tall Poster',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'fullscreen',
                                    child: Text(
                                      isAr
                                          ? 'ملء الشاشة تقريباً (Full-Size Modal)'
                                          : 'Full-Size Screen Modal',
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _bannerSize = val);
                                  }
                                },
                              ),
                              second: DropdownButtonFormField<String>(
                                initialValue: _imageFit,
                                decoration: InputDecoration(
                                  labelText: isAr
                                      ? 'ملاءمة الصورة (Image Fit)'
                                      : 'Image Fit Mode',
                                  prefixIcon: const Icon(Icons.crop_free_rounded),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'cover',
                                    child: Text(
                                      isAr
                                          ? 'ملء الحواف (Cover / Full Bleed)'
                                          : 'Cover (Fill Edge-to-Edge)',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'contain',
                                    child: Text(
                                      isAr
                                          ? 'إظهار الصورة كاملة بدون قص (Contain)'
                                          : 'Contain (Show Full Image)',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'fill',
                                    child: Text(
                                      isAr
                                          ? 'تمديد كامل (Stretch to Fill)'
                                          : 'Stretch to Fill',
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _imageFit = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildResponsiveRow(
                              isMobile: isMobile,
                              first: Row(
                                children: [
                                  const Icon(
                                    Icons.rounded_corner_rounded,
                                    size: 20,
                                    color: AdminTheme.primaryOrange,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isAr
                                        ? 'استدارة الحواف: ${_borderRadius.toInt()}px'
                                        : 'Corner Radius: ${_borderRadius.toInt()}px',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Expanded(
                                    child: Slider(
                                      value: _borderRadius,
                                      min: 0,
                                      max: 36,
                                      divisions: 18,
                                      activeColor: AdminTheme.primaryOrange,
                                      onChanged: (val) {
                                        setState(() => _borderRadius = val);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              second: DropdownButtonFormField<String>(
                                initialValue: _closeButtonPosition,
                                decoration: InputDecoration(
                                  labelText: isAr
                                      ? 'موقع زر الإغلاق (X)'
                                      : 'Close Button (X) Position',
                                  prefixIcon: const Icon(Icons.close_rounded),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'top_left',
                                    child: Text(
                                      isAr ? 'أعلى اليسار (Top Left)' : 'Top Left',
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'top_right',
                                    child: Text(
                                      isAr
                                          ? 'أعلى اليمين (Top Right)'
                                          : 'Top Right',
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _closeButtonPosition = val);
                                  }
                                },
                              ),
                            ),

                            const Divider(height: 28),

                            // ── 2. Promo Code Box on Banner ──
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              secondary: Icon(
                                Icons.confirmation_number_rounded,
                                color: _showBannerPromoCode
                                    ? AdminTheme.primaryOrange
                                    : AdminTheme.textMedium,
                              ),
                              title: Text(
                                isAr
                                    ? '2. إضافة كود خصم تفاعلي داخل البانر (مع زر نسخ الكود)'
                                    : '2. Show Interactive Promo Code Box on Banner (With Copy Button)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'يسمح للمستخدم بنسخ كود الخصم بضغطة واحدة مباشرة من البانر المنبثق'
                                    : 'Displays a festive promo code badge with one-tap copy to clipboard',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminTheme.textMedium,
                                ),
                              ),
                              activeThumbColor: AdminTheme.primaryOrange,
                              value: _showBannerPromoCode,
                              onChanged: (val) {
                                setState(() {
                                  _showBannerPromoCode = val;
                                  if (val &&
                                      _promoCodeController.text
                                          .trim()
                                          .isEmpty) {
                                    _promoCodeController.text = 'ZSPEED50';
                                  }
                                });
                              },
                            ),
                            if (_showBannerPromoCode) ...[
                              const SizedBox(height: 10),
                              _buildResponsiveRow(
                                isMobile: isMobile,
                                first: TextFormField(
                                  controller: _promoCodeController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: isAr
                                        ? 'كود الخصم (Promo Code)'
                                        : 'Promo Code (e.g. ZSPEED50)',
                                    prefixIcon: const Icon(
                                      Icons.local_offer_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                second: _PromoCodeSearchDropdownInput(
                                  selectedCode: _promoCodeController.text,
                                  onChanged: (code) {
                                    setState(() {
                                      _promoCodeController.text = code ?? '';
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildResponsiveRow(
                                isMobile: isMobile,
                                first: TextFormField(
                                  controller: _promoDiscountEnController,
                                  decoration: InputDecoration(
                                    labelText:
                                        'Discount Badge Label (EN - e.g. SAVE 20%)',
                                    prefixIcon: const Icon(
                                      Icons.auto_awesome_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                second: TextFormField(
                                  controller: _promoDiscountArController,
                                  textDirection: TextDirection.rtl,
                                  decoration: InputDecoration(
                                    labelText:
                                        'شارة الخصم (عربي - مثال: خصم 50 جنيه)',
                                    prefixIcon: const Icon(
                                      Icons.auto_awesome_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            const Divider(height: 28),

                            // ── 3. Live Countdown Timer on Banner ──
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              secondary: Icon(
                                Icons.timer_rounded,
                                color: _showBannerTimer
                                    ? AdminTheme.primaryOrange
                                    : AdminTheme.textMedium,
                              ),
                              title: Text(
                                isAr
                                    ? '3. إضافة عداد تنازلي للعرض (Live Countdown Timer)'
                                    : '3. Show Live Countdown Timer on Banner',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'يعرض عداداً تنازلياً حياً بالثواني والدقائق والساعات لتحفيز الطلب السريع'
                                    : 'Displays a live ticking countdown clock (Days : Hrs : Min : Sec) inside the banner',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminTheme.textMedium,
                                ),
                              ),
                              activeThumbColor: AdminTheme.primaryOrange,
                              value: _showBannerTimer,
                              onChanged: (val) {
                                setState(() {
                                  _showBannerTimer = val;
                                  if (val &&
                                      _timerEndTime.isBefore(DateTime.now())) {
                                    _timerEndTime = DateTime.now().add(
                                      const Duration(hours: 24),
                                    );
                                  }
                                });
                              },
                            ),
                            if (_showBannerTimer) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+1 ساعة' : '+1 Hour',
                                    duration: const Duration(hours: 1),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+3 ساعات' : '+3 Hours',
                                    duration: const Duration(hours: 3),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+6 ساعات' : '+6 Hours',
                                    duration: const Duration(hours: 6),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+12 ساعة' : '+12 Hours',
                                    duration: const Duration(hours: 12),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+24 ساعة' : '+24 Hours',
                                    duration: const Duration(hours: 24),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+3 أيام' : '+3 Days',
                                    duration: const Duration(days: 3),
                                  ),
                                  _buildTimerQuickPresetChip(
                                    label: isAr ? '+7 أيام' : '+7 Days',
                                    duration: const Duration(days: 7),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminTheme.primaryOrange.withValues(
                                    alpha: 0.06,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AdminTheme.primaryOrange.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.event_available_rounded,
                                      color: AdminTheme.primaryOrange,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        isAr
                                            ? 'تاريخ ووقت انتهاء العرض: ${_timerEndTime.toLocal().toString().substring(0, 16)}'
                                            : 'Offer Ends At: ${_timerEndTime.toLocal().toString().substring(0, 16)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AdminTheme.textDark,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: _pickBannerTimerEndDateTime,
                                      icon: const Icon(
                                        Icons.edit_calendar_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isAr ? 'تحديد الوقت' : 'Pick Date/Time',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildResponsiveRow(
                                isMobile: isMobile,
                                first: TextFormField(
                                  controller: _timerLabelEnController,
                                  decoration: InputDecoration(
                                    labelText:
                                        'Timer Header (EN - e.g. OFFER ENDS IN)',
                                    prefixIcon: const Icon(
                                      Icons.hourglass_top_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                second: TextFormField(
                                  controller: _timerLabelArController,
                                  textDirection: TextDirection.rtl,
                                  decoration: InputDecoration(
                                    labelText:
                                        'عنوان العداد (عربي - ينتهي العرض خلال)',
                                    prefixIcon: const Icon(
                                      Icons.hourglass_top_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  isAr
                                      ? 'إخفاء البانر تلقائياً بعد انتهاء العداد التنازلي'
                                      : 'Auto-Hide Startup Banner After Timer Expires',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                activeThumbColor: AdminTheme.primaryOrange,
                                value: _hideBannerWhenExpired,
                                onChanged: (val) => setState(
                                  () => _hideBannerWhenExpired = val,
                                ),
                              ),
                            ],

                            const Divider(height: 28),

                            // ── 4. Color Themes & Visual Style ──
                            Text(
                              isAr
                                  ? '4. ألوان وثيم البانر (Color Theme & Visuals)'
                                  : '4. Banner Color Theme & Visual Customization',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AdminTheme.textDark,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _buildThemePresetChip(
                                  id: 'festive_red',
                                  label: isAr
                                      ? 'أحمر احتفالي وذهبي (مبروك)'
                                      : 'Festive Red & Gold',
                                  primary: const Color(0xFFB71C1C),
                                  accent: const Color(0xFFFFC107),
                                ),
                                _buildThemePresetChip(
                                  id: 'zspeed_orange',
                                  label: isAr
                                      ? 'برتقالي Z_Speed'
                                      : 'Z_Speed Orange',
                                  primary: const Color(0xFFFF6B00),
                                  accent: const Color(0xFFFFD54F),
                                ),
                                _buildThemePresetChip(
                                  id: 'midnight_gold',
                                  label: isAr
                                      ? 'أسود فاخر وذهبي'
                                      : 'Midnight Luxury Gold',
                                  primary: const Color(0xFF111827),
                                  accent: const Color(0xFFF59E0B),
                                ),
                                _buildThemePresetChip(
                                  id: 'emerald_deal',
                                  label: isAr
                                      ? 'أخضر زمردي للعروض'
                                      : 'Emerald Flash Deal',
                                  primary: const Color(0xFF065F46),
                                  accent: const Color(0xFF34D399),
                                ),
                                _buildThemePresetChip(
                                  id: 'royal_purple',
                                  label: isAr
                                      ? 'بنفسجي ملكي'
                                      : 'Royal Purple Promo',
                                  primary: const Color(0xFF4C1D95),
                                  accent: const Color(0xFFF472B6),
                                ),
                              ],
                            ),
                            if (_bannerStyle == 'rich_card')
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  isAr
                                      ? 'إظهار الخطوط الذهبية الاحتفالية أسفل البطاقة'
                                      : 'Show Festive Diagonal Stripes on Card',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                activeThumbColor: AdminTheme.primaryOrange,
                                value: _showFestiveStripes,
                                onChanged: (val) =>
                                    setState(() => _showFestiveStripes = val),
                              ),

                            const Divider(height: 28),

                            // ── 5. Action Button & Launch Frequency ──
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                isAr
                                    ? '5. إظهار زر إجراء أسفل البانر (مثل: أطلب دلوقتي)'
                                    : '5. Show Bottom Action Button (e.g. "Order Now")',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'إذا كانت الصورة المرفوعة تحتوي بالفعل على الزر مرسوماً بداخلها، يمكنك إيقاف هذا الخيار'
                                    : 'Turn off if your uploaded poster image already has a button drawn inside it',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminTheme.textMedium,
                                ),
                              ),
                              activeThumbColor: AdminTheme.primaryOrange,
                              value: _showBannerCtaButton,
                              onChanged: (val) =>
                                  setState(() => _showBannerCtaButton = val),
                            ),
                            if (_showBannerCtaButton ||
                                _bannerStyle == 'rich_card') ...[
                              const SizedBox(height: 10),
                              _buildResponsiveRow(
                                isMobile: isMobile,
                                first: TextFormField(
                                  controller: _ctaTextEnController,
                                  decoration: InputDecoration(
                                    labelText: 'Button Label (English)',
                                    prefixIcon: const Icon(
                                      Icons.smart_button_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                second: TextFormField(
                                  controller: _ctaTextArController,
                                  textDirection: TextDirection.rtl,
                                  decoration: InputDecoration(
                                    labelText: 'نص الزر (عربي)',
                                    prefixIcon: const Icon(
                                      Icons.smart_button_rounded,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                isAr
                                    ? 'إظهار البانر عند كل فتح للتطبيق (طالما نشط)'
                                    : 'Show on Every App Start (While Active)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                _showBannerEveryLaunch
                                    ? (isAr
                                        ? 'سيظهر البانر للمستخدم في كل مرة يفتح فيها التطبيق حتى يتم إيقافه'
                                        : 'Banner will pop up every time the user launches the app until disabled')
                                    : (isAr
                                        ? 'سيظهر البانر مرة واحدة فقط لكل مستخدم'
                                        : 'Banner will pop up only once per user'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminTheme.textMedium,
                                ),
                              ),
                              activeThumbColor: AdminTheme.primaryOrange,
                              value: _showBannerEveryLaunch,
                              onChanged: (val) =>
                                  setState(() => _showBannerEveryLaunch = val),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AdminTheme.primaryOrange,
                                  side: const BorderSide(
                                    color: AdminTheme.primaryOrange,
                                    width: 1.5,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.visibility_rounded),
                                label: Text(
                                  isAr
                                      ? 'معاينة البانر المنبثق الآن'
                                      : 'Preview Startup Popup Banner Now',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                onPressed: () {
                                  BroadcastBannerDialog.show(
                                    context,
                                    banner: _buildPreviewBannerData(),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Section 5: Delivery & Priority Settings
                    _buildCardSection(
                      title: l10n.deliveryConfigLabel,
                      icon: Icons.tune_outlined,
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              l10n.sendFcmPush,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            activeThumbColor: AdminTheme.primaryOrange,
                            value: _sendPush,
                            onChanged: (val) => setState(() => _sendPush = val),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              l10n.storeInAppInbox,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            activeThumbColor: AdminTheme.primaryOrange,
                            value: _storeInApp,
                            onChanged: (val) =>
                                setState(() => _storeInApp = val),
                          ),
                          const SizedBox(height: 12),
                          _buildResponsiveRow(
                            isMobile: isMobile,
                            first: DropdownButtonFormField<String>(
                              initialValue: _priority,
                              decoration: InputDecoration(
                                labelText: l10n.priorityLabel,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'high',
                                  child: Text(l10n.priorityHigh),
                                ),
                                DropdownMenuItem(
                                  value: 'normal',
                                  child: Text(l10n.priorityNormal),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _priority = val);
                                }
                              },
                            ),
                            second: DropdownButtonFormField<String>(
                              initialValue: _sound,
                              decoration: InputDecoration(
                                labelText: l10n.soundLabel,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'default',
                                  child: Text(l10n.soundDefault),
                                ),
                                DropdownMenuItem(
                                  value: 'alert',
                                  child: Text(l10n.soundAlert),
                                ),
                                DropdownMenuItem(
                                  value: 'silent',
                                  child: Text(l10n.soundSilent),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _sound = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Lockscreen Live Preview
                    Text(
                      l10n.previewHeader,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AdminTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AdminTheme.primaryOrange.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: AdminTheme.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.notifications_active_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? (_titleArController.text.isNotEmpty
                                          ? _titleArController.text
                                          : (_titleEnController.text.isNotEmpty
                                              ? _titleEnController.text
                                              : 'معاينة عنوان الإشعار'))
                                      : (_titleEnController.text.isNotEmpty
                                          ? _titleEnController.text
                                          : (_titleArController.text.isNotEmpty
                                              ? _titleArController.text
                                              : 'Notification Title Preview')),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  isAr
                                      ? (_bodyArController.text.isNotEmpty
                                          ? _bodyArController.text
                                          : (_bodyEnController.text.isNotEmpty
                                              ? _bodyEnController.text
                                              : 'معاينة محتوى الإشعار ستظهر هنا...'))
                                      : (_bodyEnController.text.isNotEmpty
                                          ? _bodyEnController.text
                                          : (_bodyArController.text.isNotEmpty
                                              ? _bodyArController.text
                                              : 'Notification body content preview will appear here...')),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminTheme.primaryOrange,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          isLoading ? 'Sending...' : l10n.sendBroadcastButton,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: isLoading ? null : _submitBroadcast,
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAudienceChip({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedAudience == value;
    return ChoiceChip(
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 18,
        color: isSelected ? Colors.white : AdminTheme.primaryOrange,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AdminTheme.textDark,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      selectedColor: AdminTheme.primaryOrange,
      backgroundColor: AdminTheme.contentBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AdminTheme.primaryOrange : AdminTheme.borderColor,
        ),
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedAudience = value;
          });
        }
      },
    );
  }

  Widget _buildTemplateChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AdminTheme.primaryOrange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AdminTheme.primaryOrange.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AdminTheme.primaryOrange),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AdminTheme.primaryOrange,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveRow({
    required bool isMobile,
    required Widget first,
    required Widget second,
  }) {
    if (isMobile) {
      return Column(children: [first, const SizedBox(height: 16), second]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 16),
        Expanded(child: second),
      ],
    );
  }

  Widget _buildCardSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AdminTheme.primaryOrange, size: 22),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AdminTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTimerQuickPresetChip({
    required String label,
    required Duration duration,
  }) {
    return ActionChip(
      avatar: const Icon(
        Icons.schedule_rounded,
        size: 16,
        color: AdminTheme.primaryOrange,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: AdminTheme.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
      backgroundColor: AdminTheme.contentBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AdminTheme.borderColor),
      ),
      onPressed: () {
        setState(() {
          _timerEndTime = DateTime.now().add(duration);
        });
      },
    );
  }

  Widget _buildThemePresetChip({
    required String id,
    required String label,
    required Color primary,
    required Color accent,
  }) {
    final isSelected = _selectedThemePreset == id;
    return ChoiceChip(
      showCheckmark: false,
      avatar: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [primary, accent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AdminTheme.textDark,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12.5,
        ),
      ),
      selected: isSelected,
      selectedColor: primary,
      backgroundColor: AdminTheme.contentBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? primary : AdminTheme.borderColor,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onSelected: (sel) {
        if (sel) {
          _applyBannerThemePreset(id);
        }
      },
    );
  }
}

// ── User Search Dropdown Input ─────────────────────────────────────────────

class _UserOption {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String type;

  const _UserOption({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.type,
  });

  factory _UserOption.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return _UserOption(
      id: doc.id,
      name: (data['name'] as String?) ??
          (data['displayName'] as String?) ??
          'User',
      email: (data['email'] as String?) ?? '',
      phone:
          (data['phone'] as String?) ?? (data['phoneNumber'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'user',
    );
  }
}

class _UserSearchDropdownInput extends StatelessWidget {
  const _UserSearchDropdownInput({
    required this.selectedUserId,
    required this.onChanged,
  });

  final String selectedUserId;
  final ValueChanged<_UserOption?> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedUserId.trim().isNotEmpty;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        final users = (snapshot.data?.docs ?? [])
            .map((doc) => _UserOption.fromFirestore(doc))
            .toList();

        final selectedUser = hasSelection
            ? users.firstWhere(
                (u) => u.id == selectedUserId,
                orElse: () => _UserOption(
                  id: selectedUserId,
                  name: 'UID: $selectedUserId',
                  email: '',
                  phone: '',
                  type: 'user',
                ),
              )
            : null;

        return InkWell(
          onTap: () => _showSearchModal(context, users),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Target Specific User *',
              hintText: 'Search and select target user...',
              prefixIcon: const Icon(
                Icons.person_pin_rounded,
                color: AdminTheme.primaryOrange,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasSelection)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: 'Clear selection',
                      onPressed: () => onChanged(null),
                    ),
                  const Icon(Icons.arrow_drop_down),
                  const SizedBox(width: 8),
                ],
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              hasSelection
                  ? '${selectedUser?.name} (${selectedUser?.email.isNotEmpty == true ? selectedUser!.email : selectedUser?.id})'
                  : 'Tap to search & select user by name, email, phone or UID...',
              style: TextStyle(
                fontSize: 14,
                fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
                color: hasSelection ? AdminTheme.textDark : AdminTheme.textMedium,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  void _showSearchModal(BuildContext context, List<_UserOption> users) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _UserSearchDialog(
        users: users,
        selectedUserId: selectedUserId,
        onSelected: (user) {
          onChanged(user);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }
}

class _UserSearchDialog extends StatefulWidget {
  const _UserSearchDialog({
    required this.users,
    required this.selectedUserId,
    required this.onSelected,
  });

  final List<_UserOption> users;
  final String selectedUserId;
  final ValueChanged<_UserOption?> onSelected;

  @override
  State<_UserSearchDialog> createState() => _UserSearchDialogState();
}

class _UserSearchDialogState extends State<_UserSearchDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.users.where((u) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q) ||
          u.id.toLowerCase().contains(q);
    }).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Select Target User',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search user by name, email, phone or UID...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No users found matching "$_query"',
                        style: TextStyle(color: AdminTheme.textMedium),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final u = filtered[i];
                        final isSelected = widget.selectedUserId == u.id;

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          tileColor: isSelected
                              ? AdminTheme.primaryOrange.withValues(alpha: 0.1)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: AdminTheme.primaryOrange
                                .withValues(alpha: 0.1),
                            child: const Icon(Icons.person,
                                color: AdminTheme.primaryOrange, size: 20),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  u.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  u.type.toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.black87),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            u.email.isNotEmpty
                                ? u.email
                                : (u.phone.isNotEmpty
                                    ? u.phone
                                    : 'UID: ${u.id}'),
                            style: TextStyle(
                                fontSize: 11, color: AdminTheme.textMedium),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle,
                                  color: AdminTheme.primaryOrange, size: 20)
                              : null,
                          onTap: () => widget.onSelected(u),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

// ── Vendor Search Dropdown Input ───────────────────────────────────────────

class _VendorOptionBroadcast {
  final String id;
  final String name;
  final String? nameAr;
  final String? logoUrl;

  const _VendorOptionBroadcast({
    required this.id,
    required this.name,
    this.nameAr,
    this.logoUrl,
  });

  factory _VendorOptionBroadcast.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return _VendorOptionBroadcast(
      id: doc.id,
      name: (data['name'] as String?) ??
          (data['restaurantName'] as String?) ??
          doc.id,
      nameAr: data['nameAr'] as String?,
      logoUrl:
          (data['logoUrl'] as String?) ?? (data['coverImageUrl'] as String?),
    );
  }
}

class _VendorSearchDropdownInput extends StatelessWidget {
  const _VendorSearchDropdownInput({
    required this.selectedVendorId,
    required this.onChanged,
  });

  final String selectedVendorId;
  final ValueChanged<_VendorOptionBroadcast?> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedVendorId.trim().isNotEmpty;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('vendors').snapshots(),
      builder: (context, snapshot) {
        final vendors = (snapshot.data?.docs ?? [])
            .map((doc) => _VendorOptionBroadcast.fromFirestore(doc))
            .toList();

        final selectedVendor = hasSelection
            ? vendors.firstWhere(
                (v) => v.id == selectedVendorId,
                orElse: () => _VendorOptionBroadcast(
                  id: selectedVendorId,
                  name: 'Vendor ID: $selectedVendorId',
                ),
              )
            : null;

        return InkWell(
          onTap: () => _showSearchModal(context, vendors),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Target Vendor / Restaurant *',
              hintText: 'Search & select a vendor...',
              prefixIcon: const Icon(
                Icons.storefront_outlined,
                color: AdminTheme.primaryOrange,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasSelection)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: 'Clear vendor',
                      onPressed: () => onChanged(null),
                    ),
                  const Icon(Icons.arrow_drop_down),
                  const SizedBox(width: 8),
                ],
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              hasSelection
                  ? '${selectedVendor?.name} (ID: ${selectedVendor?.id})'
                  : 'Tap to search & select target vendor...',
              style: TextStyle(
                fontSize: 14,
                fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
                color: hasSelection ? AdminTheme.textDark : AdminTheme.textMedium,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  void _showSearchModal(
      BuildContext context, List<_VendorOptionBroadcast> vendors) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _VendorSearchDialogBroadcast(
        vendors: vendors,
        selectedVendorId: selectedVendorId,
        onSelected: (vendor) {
          onChanged(vendor);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }
}

class _VendorSearchDialogBroadcast extends StatefulWidget {
  const _VendorSearchDialogBroadcast({
    required this.vendors,
    required this.selectedVendorId,
    required this.onSelected,
  });

  final List<_VendorOptionBroadcast> vendors;
  final String selectedVendorId;
  final ValueChanged<_VendorOptionBroadcast?> onSelected;

  @override
  State<_VendorSearchDialogBroadcast> createState() =>
      _VendorSearchDialogBroadcastState();
}

class _VendorSearchDialogBroadcastState
    extends State<_VendorSearchDialogBroadcast> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.vendors.where((v) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return v.name.toLowerCase().contains(q) ||
          (v.nameAr != null && v.nameAr!.toLowerCase().contains(q)) ||
          v.id.toLowerCase().contains(q);
    }).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Select Target Vendor',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search by vendor name, Arabic name, or ID...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No vendors found matching "$_query"',
                        style: TextStyle(color: AdminTheme.textMedium),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final v = filtered[i];
                        final isSelected = widget.selectedVendorId == v.id;

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          tileColor: isSelected
                              ? AdminTheme.primaryOrange.withValues(alpha: 0.1)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: AdminTheme.primaryOrange
                                .withValues(alpha: 0.1),
                            backgroundImage:
                                v.logoUrl != null && v.logoUrl!.isNotEmpty
                                    ? NetworkImage(v.logoUrl!)
                                    : null,
                            child: v.logoUrl == null || v.logoUrl!.isEmpty
                                ? const Icon(Icons.storefront,
                                    color: AdminTheme.primaryOrange, size: 20)
                                : null,
                          ),
                          title: Text(
                            v.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Text(
                            'ID: ${v.id}${v.nameAr != null && v.nameAr!.isNotEmpty ? " • ${v.nameAr}" : ""}',
                            style: TextStyle(
                                fontSize: 11, color: AdminTheme.textMedium),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle,
                                  color: AdminTheme.primaryOrange, size: 20)
                              : null,
                          onTap: () => widget.onSelected(v),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

// ── Promo Code Search Dropdown Input ───────────────────────────────────────

class _PromoCodeOptionBroadcast {
  final String id;
  final String code;
  final String type;

  const _PromoCodeOptionBroadcast({
    required this.id,
    required this.code,
    required this.type,
  });

  factory _PromoCodeOptionBroadcast.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return _PromoCodeOptionBroadcast(
      id: doc.id,
      code: (data['code'] as String?) ?? doc.id,
      type: (data['type'] as String?) ?? 'percentage',
    );
  }
}

class _PromoCodeSearchDropdownInput extends StatelessWidget {
  const _PromoCodeSearchDropdownInput({
    required this.selectedCode,
    required this.onChanged,
  });

  final String selectedCode;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedCode.trim().isNotEmpty;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('promoCodes').snapshots(),
      builder: (context, snapshot) {
        final promos = (snapshot.data?.docs ?? [])
            .map((doc) => _PromoCodeOptionBroadcast.fromFirestore(doc))
            .toList();

        return InkWell(
          onTap: () => _showSearchModal(context, promos),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Attached Promo Code',
              hintText: 'Search & select a promo code...',
              prefixIcon: const Icon(
                Icons.confirmation_number,
                color: AdminTheme.primaryOrange,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasSelection)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: 'Clear promo code',
                      onPressed: () => onChanged(null),
                    ),
                  const Icon(Icons.arrow_drop_down),
                  const SizedBox(width: 8),
                ],
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              hasSelection
                  ? 'Promo Code: $selectedCode'
                  : 'Tap to search & select promo code...',
              style: TextStyle(
                fontSize: 14,
                fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
                color: hasSelection ? AdminTheme.textDark : AdminTheme.textMedium,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  void _showSearchModal(
      BuildContext context, List<_PromoCodeOptionBroadcast> promos) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _PromoCodeSearchDialog(
        promos: promos,
        selectedCode: selectedCode,
        onSelected: (code) {
          onChanged(code);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }
}

class _PromoCodeSearchDialog extends StatefulWidget {
  const _PromoCodeSearchDialog({
    required this.promos,
    required this.selectedCode,
    required this.onSelected,
  });

  final List<_PromoCodeOptionBroadcast> promos;
  final String selectedCode;
  final ValueChanged<String?> onSelected;

  @override
  State<_PromoCodeSearchDialog> createState() => _PromoCodeSearchDialogState();
}

class _PromoCodeSearchDialogState extends State<_PromoCodeSearchDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.promos.where((p) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return p.code.toLowerCase().contains(q) || p.type.toLowerCase().contains(q);
    }).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Select Promo Code',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search promo code...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No promo codes match "$_query"',
                        style: TextStyle(color: AdminTheme.textMedium),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final p = filtered[i];
                        final isSelected = widget.selectedCode == p.code;

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          tileColor: isSelected
                              ? AdminTheme.primaryOrange.withValues(alpha: 0.1)
                              : null,
                          leading: CircleAvatar(
                            backgroundColor: AdminTheme.primaryOrange
                                .withValues(alpha: 0.1),
                            child: const Icon(Icons.local_offer,
                                color: AdminTheme.primaryOrange, size: 20),
                          ),
                          title: Text(
                            p.code,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            'Type: ${p.type}',
                            style: TextStyle(
                                fontSize: 11, color: AdminTheme.textMedium),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle,
                                  color: AdminTheme.primaryOrange, size: 20)
                              : null,
                          onTap: () => widget.onSelected(p.code),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
