import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:z_speed/core/enums/order_enums.dart';
import 'package:z_speed/core/enums/user_enums.dart';
import 'package:z_speed/core/services/payment_guard.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
import 'package:z_speed/features/cart/cubit/cart_cubit.dart';
import 'package:z_speed/features/customer/model/saved_address.dart';
import 'package:z_speed/features/order/view/order_tracking_screen.dart';
import 'package:z_speed/features/payment/view/card_payment_screen.dart';
import 'package:z_speed/features/order/cubit/checkout_cubit.dart';
import 'package:z_speed/features/order/cubit/checkout_state.dart';
import 'package:z_speed/features/order/datasource/promo_code_datasource.dart';
import 'package:z_speed/features/order/model/promo_code.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:z_speed/features/customer/widgets/address_details_dialog.dart';

/// Checkout screen — order summary, delivery info, payment, and submission.
///
/// Replaces the old PaymentPage with real Firestore order creation.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();
  final _promoController = TextEditingController();
  bool _isPickingLocation = false;
  bool _isProcessingOrder = false;

  @override
  void initState() {
    super.initState();

    // Initialize checkout (load restaurant details)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CheckoutCubit>().init();
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _noteController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkoutCubit = context.read<CheckoutCubit>();
    final checkoutState = context.watch<CheckoutCubit>().state;
    final cartState = context.watch<CartCubit>().state;

    // Sync _addressController with state on load if empty but state has an address
    if (_addressController.text.isEmpty &&
        checkoutState.deliveryAddress.isNotEmpty) {
      _addressController.text = checkoutState.deliveryAddress;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.checkout,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF35535), Color(0xFFFF9800)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: checkoutState.isBusy
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Restaurant name header
                  if (checkoutState.restaurant != null) ...[
                    _buildRestaurantHeader(
                      checkoutState.restaurantName,
                      checkoutState.restaurant?.logoUrl,
                    ),
                    if (checkoutState.restaurant != null &&
                        !checkoutState.restaurant!.isOpen) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2C1517)
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFFEF4444).withValues(alpha: 0.3)
                                : Colors.red.shade400,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.storefront_rounded,
                              color: isDark
                                  ? const Color(0xFFF87171)
                                  : Colors.red.shade900,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                )!.vendorCurrentlyClosed(
                                  checkoutState.restaurant?.vendorType.label ??
                                      (Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'ar'
                                          ? 'المتجر'
                                          : 'Vendor'),
                                ),
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFFF87171)
                                      : Colors.red.shade900,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (checkoutState.restaurant != null &&
                        checkoutState.restaurant!.isBusy) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2E2415)
                              : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.3)
                                : Colors.amber.shade400,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time_filled_rounded,
                              color: isDark
                                  ? const Color(0xFFFBBF24)
                                  : Colors.amber.shade900,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                )!.vendorCurrentlyBusy,
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFFFBBF24)
                                      : Colors.amber.shade900,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 20),

                  // Order summary section
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.orderSummarySection,
                  ),
                  const SizedBox(height: 12),
                  _buildOrderItemsList(cartState.items),

                  const SizedBox(height: 24),

                  // Delivery address section
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.deliveryAddressSection,
                  ),
                  const SizedBox(height: 12),
                  _buildDeliveryAddressInput(checkoutCubit),

                  const SizedBox(height: 24),

                  // Delivery instructions
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.deliveryInstructionsSection,
                  ),
                  const SizedBox(height: 12),
                  _buildDeliveryNoteInput(checkoutCubit),

                  const SizedBox(height: 24),

                  // Payment method section
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.paymentMethodSection,
                  ),
                  const SizedBox(height: 12),
                  _buildPaymentMethodSelector(checkoutCubit, checkoutState),

                  const SizedBox(height: 24),

                  // Promo code section
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.promoCodeSection,
                  ),
                  const SizedBox(height: 12),
                  _buildPromoCodeInput(checkoutCubit),

                  const SizedBox(height: 24),

                  // Price breakdown
                  _buildSectionHeader(
                    AppLocalizations.of(context)!.priceBreakdownSection,
                  ),
                  const SizedBox(height: 12),
                  _buildPriceBreakdown(checkoutState),

                  const SizedBox(height: 16),

                  // Validation errors
                  if (checkoutState.validationErrors.isNotEmpty)
                    _buildValidationErrors(checkoutState.validationErrors),

                  const SizedBox(height: 100), // Space for sticky button
                ],
              ),
            ),
      bottomNavigationBar: _buildCheckoutFooter(checkoutCubit, checkoutState),
    );
  }

  Widget _buildRestaurantHeader(String name, String? logoUrl) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFF35535).withValues(alpha: 0.15),
                  const Color(0xFFFF9800).withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: logoUrl != null && logoUrl.isNotEmpty
                  ? Image.network(
                      logoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.storefront_rounded,
                        color: Color(0xFFF35535),
                        size: 24,
                      ),
                    )
                  : const Icon(
                      Icons.storefront_rounded,
                      color: Color(0xFFF35535),
                      size: 24,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: isDark ? Colors.white : const Color(0xFF1A1A2E),
      ),
    );
  }

  Widget _buildOrderItemsList(List items) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF35535).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.fastfood_outlined,
                              color: Color(0xFFF35535),
                              size: 22,
                            ),
                      )
                    : const Icon(
                        Icons.fastfood_outlined,
                        color: Color(0xFFF35535),
                        size: 22,
                      ),
              ),
            ),
            title: Text(
              item.menuItemName,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.selectedAddons.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 4),
                    child: Text(
                      item.selectedAddons.map((a) => a.name).join(', '),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                if (item.specialNote != null && item.specialNote!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text(
                      '"${item.specialNote}"',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      AppLocalizations.of(
                        context,
                      )!.egpAmount(item.unitPrice.toStringAsFixed(2)),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '× ${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.measureType.label}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFF35535),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Text(
              AppLocalizations.of(
                context,
              )!.egpAmount(item.itemTotal.toStringAsFixed(2).toString()),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: isDark ? Colors.white : const Color(0xFF1A1A2E),
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDetailedAddress(SavedAddress savedAddr) {
    final isArabic = AppLocalizations.of(context)!.localeName == 'ar';
    if (isArabic) {
      final typeText = savedAddr.type == 'apartment'
          ? 'شقة'
          : (savedAddr.type == 'villa' ? 'فيلا' : 'مكتب');
      final buildingLabelText = savedAddr.type == 'villa' ? 'فيلا' : 'مبنى';
      final apartmentText =
          savedAddr.apartment != null && savedAddr.apartment!.isNotEmpty
          ? '، شقة: ${savedAddr.apartment}'
          : '';
      final floorText = savedAddr.floor != null && savedAddr.floor!.isNotEmpty
          ? '، دور: ${savedAddr.floor}'
          : '';
      final streetText =
          savedAddr.street != null && savedAddr.street!.isNotEmpty
          ? '، شارع: ${savedAddr.street}'
          : '';
      final landmarkText =
          savedAddr.landmark != null && savedAddr.landmark!.isNotEmpty
          ? '، علامة مميزة: ${savedAddr.landmark}'
          : '';
      final phoneText = savedAddr.phone != null && savedAddr.phone!.isNotEmpty
          ? '، هاتف: ${savedAddr.phone}'
          : '';

      return '$typeText ($buildingLabelText: ${savedAddr.building}$apartmentText$floorText$streetText$landmarkText$phoneText). المنطقة: ${savedAddr.address}';
    } else {
      final typeText = savedAddr.type == 'apartment'
          ? 'Apartment'
          : (savedAddr.type == 'villa' ? 'Villa' : 'Office');
      final buildingLabelText = savedAddr.type == 'villa'
          ? 'Villa'
          : 'Building';
      final apartmentText =
          savedAddr.apartment != null && savedAddr.apartment!.isNotEmpty
          ? ', Apt: ${savedAddr.apartment}'
          : '';
      final floorText = savedAddr.floor != null && savedAddr.floor!.isNotEmpty
          ? ', Floor: ${savedAddr.floor}'
          : '';
      final streetText =
          savedAddr.street != null && savedAddr.street!.isNotEmpty
          ? ', Street: ${savedAddr.street}'
          : '';
      final landmarkText =
          savedAddr.landmark != null && savedAddr.landmark!.isNotEmpty
          ? ', Landmark: ${savedAddr.landmark}'
          : '';
      final phoneText = savedAddr.phone != null && savedAddr.phone!.isNotEmpty
          ? ', Phone: ${savedAddr.phone}'
          : '';

      return '$typeText ($buildingLabelText: ${savedAddr.building}$apartmentText$floorText$streetText$landmarkText$phoneText). Area: ${savedAddr.address}';
    }
  }

  void _applyDetailedAddress(
    CheckoutCubit cubit,
    AuthCubit authCubit,
    SavedAddress savedAddr,
  ) {
    final formatted = _formatDetailedAddress(savedAddr);
    setState(() {
      _addressController.text = formatted;
    });
    cubit.setDeliveryAddress(
      formatted,
      lat: savedAddr.latitude,
      lng: savedAddr.longitude,
    );
    authCubit.addSavedAddress(savedAddr);
  }

  /// Shows saved addresses bottom sheet. Returns true if user picked one.
  Future<bool> _showSavedAddressPicker(
    CheckoutCubit cubit,
    List<SavedAddress> savedAddresses,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<SavedAddress>(
      context: context,
      useRootNavigator: true,
      backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(sheetContext)!.savedAddresses,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(
                      Icons.close,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.black54,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: savedAddresses.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
                ),
                itemBuilder: (context, index) {
                  final addr = savedAddresses[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFFF35535),
                        size: 22,
                      ),
                    ),
                    title: Text(
                      addr.label,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      addr.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                    ),
                    onTap: () => Navigator.pop(sheetContext, addr),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null) return false;

    final formatted = _formatDetailedAddress(picked);
    setState(() => _addressController.text = formatted);
    cubit.setDeliveryAddress(
      formatted,
      lat: picked.latitude,
      lng: picked.longitude,
    );
    return true;
  }

  Widget _buildDeliveryAddressInput(CheckoutCubit cubit) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasAddress = _addressController.text.isNotEmpty;
    final authCubit = context.read<AuthCubit>();
    final savedAddresses = authCubit.currentUser?.savedAddresses ?? [];

    return Column(
      children: [
        // Saved addresses quick-pick (shown only when addresses exist)
        if (savedAddresses.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showSavedAddressPicker(cubit, savedAddresses),
                icon: const Icon(
                  Icons.bookmark_outline,
                  color: Color(0xFFF35535),
                  size: 18,
                ),
                label: Text(
                  AppLocalizations.of(context)!.savedAddresses,
                  style: const TextStyle(
                    color: Color(0xFFF35535),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFF35535), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF181B26)
                : (hasAddress ? Colors.white : const Color(0xFFFFF9F6)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF2A2F40)
                  : (hasAddress
                        ? Colors.grey.shade100
                        : const Color(0xFFFFD4C4)),
              width: hasAddress ? 1.2 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : (hasAddress
                          ? Colors.black.withValues(alpha: 0.03)
                          : const Color(0xFFF35535).withValues(alpha: 0.04)),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _isPickingLocation
                ? null
                : () async {
                    SavedAddress? currentAddressObj;
                    // If an address is already selected, try to find it or create a transient edit model
                    if (cubit.state.deliveryAddress.isNotEmpty) {
                      currentAddressObj = savedAddresses.firstWhere(
                        (a) =>
                            (a.latitude - cubit.state.deliveryLat).abs() <
                                0.0001 &&
                            (a.longitude - cubit.state.deliveryLng).abs() <
                                0.0001,
                        orElse: () {
                          // Try parsing details from the formatted string, or fallback
                          return SavedAddress(
                            id: const Uuid().v4(),
                            label: 'CUSTOM',
                            address: cubit.state.deliveryAddress,
                            latitude: cubit.state.deliveryLat,
                            longitude: cubit.state.deliveryLng,
                          );
                        },
                      );
                    }

                    if (currentAddressObj != null) {
                      final savedAddr = await AddressDetailsDialog.show(
                        context,
                        initialLocation: LatLng(
                          currentAddressObj.latitude,
                          currentAddressObj.longitude,
                        ),
                        initialAddress: currentAddressObj.address,
                        existingAddress: currentAddressObj,
                        restaurant: cubit.state.restaurant,
                        enforceDeliveryZone: true,
                      );

                      if (savedAddr != null && mounted) {
                        _applyDetailedAddress(cubit, authCubit, savedAddr);
                      }
                    } else {
                      setState(() => _isPickingLocation = true);
                      try {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MapLocationPicker(
                              restaurant: cubit.state.restaurant,
                              enforceDeliveryZone: true,
                            ),
                          ),
                        );

                        if (result != null &&
                            result is Map<String, dynamic> &&
                            mounted) {
                          final address = result['address'] as String;
                          final lat = result['lat'] as double;
                          final lng = result['lng'] as double;

                          final savedAddr = await AddressDetailsDialog.show(
                            context,
                            initialLocation: LatLng(lat, lng),
                            initialAddress: address,
                            restaurant: cubit.state.restaurant,
                            enforceDeliveryZone: true,
                          );

                          if (savedAddr != null && mounted) {
                            _applyDetailedAddress(cubit, authCubit, savedAddr);
                          }
                        }
                      } finally {
                        if (mounted) {
                          setState(() => _isPickingLocation = false);
                        }
                      }
                    }
                  },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFFF35535).withValues(alpha: 0.12)
                          : (hasAddress
                                ? const Color(0xFFFFF3E0)
                                : const Color(0xFFFFEBE3)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasAddress ? Icons.location_on : Icons.map_outlined,
                      color: const Color(0xFFF35535),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasAddress
                              ? AppLocalizations.of(context)!.deliveryLocation
                              : AppLocalizations.of(
                                  context,
                                )!.selectLocationOnMap,
                          style: TextStyle(
                            color: hasAddress
                                ? (isDark
                                      ? const Color(0xFF94A3B8)
                                      : Colors.grey.shade600)
                                : const Color(0xFFF35535),
                            fontSize: hasAddress ? 13 : 15,
                            fontWeight: hasAddress
                                ? FontWeight.normal
                                : FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hasAddress
                              ? _addressController.text
                              : AppLocalizations.of(
                                  context,
                                )!.tapToPinYourDeliveryLocation,
                          style: TextStyle(
                            color: hasAddress
                                ? (isDark
                                      ? Colors.white
                                      : const Color(0xFF1A1A2E))
                                : (isDark
                                      ? const Color(0xFF64748B)
                                      : Colors.grey.shade500),
                            fontSize: hasAddress ? 15 : 13,
                            fontWeight: hasAddress
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    hasAddress ? Icons.edit_outlined : Icons.chevron_right,
                    color: const Color(0xFFF35535),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryNoteInput(CheckoutCubit cubit) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _noteController,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
        ),
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.ringDoorbellHint,
          hintStyle: TextStyle(
            color: isDark ? const Color(0xFF64748B) : Colors.grey.shade500,
          ),
          filled: true,
          fillColor: isDark ? const Color(0xFF222636) : Colors.grey.shade50,
          prefixIcon: const Icon(Icons.note_outlined, color: Color(0xFFF35535)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFF35535), width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        maxLines: 2,
        onChanged: (value) {
          cubit.setCustomerNote(value);
        },
      ),
    );
  }

  Widget _buildPaymentMethodSelector(CheckoutCubit cubit, CheckoutState state) {
    final userType = context.read<AuthCubit>().userType;
    final role = _parseRole(userType);
    final canPayByCard = canInitiateCardPayment(role);

    return RadioGroup<PaymentMethodType>(
      groupValue: state.paymentMethod,
      onChanged: (value) {
        if (value != null) {
          cubit.setPaymentMethod(value);
        }
      },
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildPaymentCardWrapper(
                isSelected: state.paymentMethod == PaymentMethodType.cash,
                child: _buildHorizontalPaymentOption(
                  cubit,
                  state,
                  PaymentMethodType.cash,
                  AppLocalizations.of(context)!.cashOnDelivery,
                  Icons.payments_outlined,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (canPayByCard) ...[
              Expanded(
                child: _buildPaymentCardWrapper(
                  isSelected: state.paymentMethod == PaymentMethodType.card,
                  child: _buildHorizontalPaymentOption(
                    cubit,
                    state,
                    PaymentMethodType.card,
                    'Card',
                    Icons.credit_card,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _buildPaymentCardWrapper(
                isSelected: state.paymentMethod == PaymentMethodType.wallet,
                isEnabled: false,
                child: _buildHorizontalPaymentOption(
                  cubit,
                  state,
                  PaymentMethodType.wallet,
                  AppLocalizations.of(context)!.mobileWallet,
                  Icons.account_balance_wallet_outlined,
                  enabled: false,
                  badge: AppLocalizations.of(context)!.comingSoon,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCardWrapper({
    required Widget child,
    required bool isSelected,
    bool isEnabled = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFFF35535).withValues(alpha: isDark ? 0.15 : 0.04)
            : (isDark ? const Color(0xFF181B26) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? const Color(0xFFF35535)
              : (isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200),
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? const Color(0xFFF35535).withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
    );
  }

  Widget _buildHorizontalPaymentOption(
    CheckoutCubit cubit,
    CheckoutState state,
    PaymentMethodType method,
    String label,
    IconData icon, {
    bool enabled = true,
    String? badge,
  }) {
    final isSelected = state.paymentMethod == method;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Shorten the labels for horizontal fit
    String displayLabel = label;
    if (method == PaymentMethodType.cash) {
      displayLabel = AppLocalizations.of(context)!.localeName == 'ar'
          ? 'نقدي'
          : 'Cash';
    } else if (method == PaymentMethodType.card) {
      displayLabel = AppLocalizations.of(context)!.localeName == 'ar'
          ? 'بطاقة'
          : 'Card';
    } else if (method == PaymentMethodType.wallet) {
      displayLabel = AppLocalizations.of(context)!.localeName == 'ar'
          ? 'محفظة'
          : 'Wallet';
    }

    return InkWell(
      onTap: enabled ? () => cubit.setPaymentMethod(method) : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.5,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 28,
                      color: enabled
                          ? (isSelected
                                ? const Color(0xFFF35535)
                                : (isDark
                                      ? const Color(0xFF94A3B8)
                                      : Colors.grey.shade600))
                          : Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      displayLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: enabled
                            ? (isSelected
                                  ? const Color(0xFFF35535)
                                  : (isDark
                                        ? Colors.white
                                        : Colors.grey.shade700))
                            : Colors.grey.shade400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF35535).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF35535),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isSelected)
              const Positioned(
                top: 8,
                right: 8,
                child: Icon(
                  Icons.check_circle,
                  color: Color(0xFFF35535),
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoCodeInput(CheckoutCubit cubit) {
    final checkoutState = context.watch<CheckoutCubit>().state;
    final isLoading = checkoutState.promoStatus == PromoStatus.loading;
    final isValid = checkoutState.promoStatus == PromoStatus.valid;
    final isInvalid = checkoutState.promoStatus == PromoStatus.invalid;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promoController,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.enterPromoCode,
                    hintStyle: TextStyle(
                      color: isDark ? const Color(0xFF64748B) : Colors.grey.shade500,
                    ),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF222636) : Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isValid
                            ? Colors.green
                            : isInvalid
                            ? Colors.red
                            : (isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isValid
                            ? Colors.green
                            : isInvalid
                            ? Colors.red.shade300
                            : (isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isValid
                            ? Colors.green
                            : isInvalid
                            ? Colors.red
                            : const Color(0xFFF35535),
                        width: 1.5,
                      ),
                    ),
                    prefixIcon: Icon(
                      Icons.local_offer_outlined,
                      color: isValid
                          ? Colors.green
                          : isInvalid
                          ? Colors.red
                          : const Color(0xFFF35535),
                    ),
                    suffixIcon: isValid
                        ? const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 20,
                          )
                        : isInvalid
                        ? const Icon(Icons.cancel, color: Colors.red, size: 20)
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () {
                        cubit.applyPromoCode(_promoController.text.trim());
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF35535),
                  disabledBackgroundColor: const Color(
                    0xFFF35535,
                  ).withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        AppLocalizations.of(context)!.apply,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
          // Feedback message
          if (checkoutState.promoMessage != null ||
              checkoutState.promoValidationResult != null) ...[
            const SizedBox(height: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isValid ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isValid ? Colors.green.shade200 : Colors.red.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isValid ? Icons.check_circle_outline : Icons.error_outline,
                    size: 16,
                    color: isValid
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _getLocalizedPromoMessage(context, checkoutState),
                      style: TextStyle(
                        fontSize: 13,
                        color: isValid
                            ? Colors.green.shade800
                            : Colors.red.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getLocalizedPromoMessage(BuildContext context, CheckoutState state) {
    final l10n = AppLocalizations.of(context)!;
    if (state.promoStatus == PromoStatus.valid && state.appliedPromo != null) {
      final promo = state.appliedPromo!;
      return switch (promo.type) {
        PromoCodeType.percentage => l10n.promoPercentageDiscountApplied(
          promo.discountValue.toStringAsFixed(0),
          state.discount.toStringAsFixed(2),
        ),
        PromoCodeType.fixed => l10n.promoFixedDiscountApplied(
          state.discount.toStringAsFixed(2),
        ),
        PromoCodeType.freeDelivery => l10n.promoFreeDeliveryApplied,
      };
    }
    if (state.promoValidationResult != null) {
      final minAmt = state.appliedPromo?.minOrderAmount ?? 0.0;
      return switch (state.promoValidationResult!) {
        PromoValidationResult.valid => l10n.promoApplied,
        PromoValidationResult.notFound => l10n.promoInvalid,
        PromoValidationResult.inactive => l10n.promoInactive,
        PromoValidationResult.expired => l10n.promoExpired,
        PromoValidationResult.maxUsageReached => l10n.promoMaxUsageReached,
        PromoValidationResult.userLimitReached => l10n.promoUserLimitReached,
        PromoValidationResult.minimumOrderNotMet => l10n.promoMinOrderNotMet(
          minAmt.toStringAsFixed(2),
        ),
        PromoValidationResult.wrongRestaurant => l10n.promoWrongRestaurant,
        PromoValidationResult.wrongUser =>
          Localizations.localeOf(context).languageCode == 'ar'
              ? 'كود الخصم هذا مخصص لحساب مستخدم آخر.'
              : 'This promo code is exclusive to another account.',
      };
    }
    return state.promoMessage ?? l10n.promoInvalid;
  }

  Widget _buildPriceBreakdown(CheckoutState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildPriceRow(
            AppLocalizations.of(context)!.subtotal,
            state.subtotal,
          ),
          if (state.deliveryDistanceKm != null) ...[
            const SizedBox(height: 10),
            _buildDeliveryFeeRow(state),
          ],
          if (state.serviceFee > 0) ...[
            const SizedBox(height: 10),
            _buildPriceRow(
              AppLocalizations.of(context)!.serviceFeeSimple,
              state.serviceFee,
            ),
          ],
          if (state.discount > 0) ...[
            const SizedBox(height: 10),
            _buildPriceRow(
              AppLocalizations.of(context)!.discountLabel,
              -state.discount,
              isDiscount: true,
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: DashedDivider(
              color: isDark ? const Color(0xFF2A2F40) : Colors.black12,
              height: 1,
              dashWidth: 6,
              dashSpace: 4,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context)!.totalLabel,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                ),
              ),
              Text(
                (state.deliveryLat != 0.0 &&
                        state.deliveryLng != 0.0 &&
                        state.deliveryDistanceKm == null)
                    ? AppLocalizations.of(context)!.calculating
                    : (state.deliveryDistanceKm == null
                          ? AppLocalizations.of(
                              context,
                            )!.egpAmount(state.subtotal.toStringAsFixed(2))
                          : AppLocalizations.of(
                              context,
                            )!.egpAmount(state.total.toStringAsFixed(2))),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFF35535),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(
    String label,
    double amount, {
    bool isDiscount = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
            fontSize: 15,
          ),
        ),
        Text(
          AppLocalizations.of(
            context,
          )!.egpAmount(amount.toStringAsFixed(2).toString()),
          style: TextStyle(
            color: isDiscount
                ? const Color(0xFF10B981)
                : (isDark ? Colors.white : const Color(0xFF1A1A2E)),
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  /// Build delivery fee row with distance information.
  Widget _buildDeliveryFeeRow(CheckoutState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distance = state.deliveryDistanceKm;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppLocalizations.of(context)!.deliveryFee,
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                fontSize: 15,
              ),
            ),
            Text(
              AppLocalizations.of(
                context,
              )!.egpAmount(state.deliveryFee.toStringAsFixed(2).toString()),
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF333333),
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
        if (distance != null && state.deliveryAddress.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                Icons.location_on,
                size: 14,
                color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Text(
                AppLocalizations.of(
                  context,
                )!.kmAway(distance.toStringAsFixed(1)),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildValidationErrors(List<String> errors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C1517) : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? const Color(0xFFEF4444).withValues(alpha: 0.3)
              : Colors.red.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline,
                color: isDark ? const Color(0xFFF87171) : Colors.red.shade700,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.pleaseFixFollowing,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? const Color(0xFFF87171) : Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...errors.map(
            (error) => Padding(
              padding: const EdgeInsetsDirectional.only(start: 28, top: 4),
              child: Text(
                '• $error',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFFFCA5A5)
                      : Colors.red.shade700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutFooter(CheckoutCubit cubit, CheckoutState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: isDark
            ? const Border(
                top: BorderSide(color: Color(0xFF2A2F40), width: 1),
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.restaurant != null && !(state.restaurant!.isOpen))
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                color: isDark ? const Color(0xFF2C1517) : Colors.red.shade50,
                child: Row(
                  children: [
                    Icon(
                      Icons.storefront_rounded,
                      color: isDark
                          ? const Color(0xFFF87171)
                          : Colors.red.shade700,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)!.vendorCurrentlyClosed(
                          state.restaurant?.vendorType.label ??
                              (Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'المتجر'
                                  : 'Vendor'),
                        ),
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFF87171)
                              : Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Builder(
              builder: (context) {
                final isVendorAvailable =
                    (state.restaurant?.isOpen ?? true) &&
                    !(state.restaurant?.isBusy ?? false);
                final canSubmit = state.canPlaceOrder && isVendorAvailable;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: canSubmit
                            ? const LinearGradient(
                                colors: [Color(0xFFF35535), Color(0xFFFF9800)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: canSubmit
                            ? null
                            : (isDark
                                  ? const Color(0xFF222636)
                                  : Colors.grey.shade300),
                        boxShadow: canSubmit
                            ? [
                                BoxShadow(
                                  color: const Color(
                                    0xFFF35535,
                                  ).withValues(alpha: 0.25),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ]
                            : null,
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed:
                            (canSubmit &&
                                !state.isSubmitting &&
                                !_isProcessingOrder)
                            ? () => _handlePlaceOrder(cubit, state)
                            : null,
                        child: (state.isSubmitting || _isProcessingOrder)
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                (state.deliveryLat != 0.0 &&
                                        state.deliveryLng != 0.0 &&
                                        state.deliveryDistanceKm == null)
                                    ? AppLocalizations.of(
                                        context,
                                      )!.placeOrderCalculating
                                    : (state.deliveryDistanceKm == null
                                          ? AppLocalizations.of(
                                              context,
                                            )!.placeOrderLabel
                                          : (state.paymentMethod ==
                                                    PaymentMethodType.card
                                                ? AppLocalizations.of(
                                                    context,
                                                  )!.placeOrderAndPay(
                                                    state.total.toStringAsFixed(
                                                      2,
                                                    ),
                                                  )
                                                : AppLocalizations.of(
                                                    context,
                                                  )!.placeOrderAmount(
                                                    state.total.toStringAsFixed(
                                                      2,
                                                    ),
                                                  ))),
                                style: TextStyle(
                                  color: canSubmit
                                      ? Colors.white
                                      : (isDark
                                            ? const Color(0xFF64748B)
                                            : Colors.grey.shade500),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  UserRole _parseRole(UserType? type) {
    switch (type) {
      case UserType.customer:
        return UserRole.customer;
      case UserType.driver:
        return UserRole.driver;
      case UserType.admin:
        return UserRole.admin;
      case UserType.vendor:
        return UserRole.vendorOwner;
      default:
        return UserRole.guest;
    }
  }

  Future<String?> _showMissingPhoneDialog() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: isDark ? const BorderSide(color: Color(0xFF2A2F40)) : BorderSide.none,
          ),
          title: Row(
            children: [
              const Icon(Icons.phone_android, color: Color(0xFFF35535)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Phone Number Required',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Please enter your mobile phone number so the captain and restaurant can contact you regarding your delivery.',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  autofocus: true,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        AppLocalizations.of(dialogContext)?.phone ??
                        'Phone Number',
                    labelStyle: TextStyle(
                      color: isDark ? const Color(0xFF94A3B8) : Colors.black54,
                    ),
                    hintText: '01000000000',
                    hintStyle: TextStyle(
                      color: isDark ? const Color(0xFF64748B) : Colors.grey,
                    ),
                    prefixIcon: Icon(
                      Icons.phone,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey,
                    ),
                    fillColor: isDark ? const Color(0xFF222636) : null,
                    filled: isDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: isDark
                          ? const BorderSide(color: Color(0xFF2A2F40))
                          : const BorderSide(),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: isDark
                          ? const BorderSide(color: Color(0xFF2A2F40))
                          : BorderSide(color: Colors.grey.shade400),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 8) {
                      return 'Please enter a valid phone number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, null),
              child: Text(
                AppLocalizations.of(dialogContext)?.cancel ?? 'Cancel',
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF35535),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, controller.text.trim());
                }
              },
              child: const Text(
                'Save & Continue',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handlePlaceOrder(
    CheckoutCubit cubit,
    CheckoutState state,
  ) async {
    if (_isProcessingOrder) return;
    setState(() {
      _isProcessingOrder = true;
    });

    try {
      final currentUser = context.read<AuthCubit>().currentUser;
      final userPhone = currentUser?.phone?.trim();
      final hasPhoneInProfile = userPhone != null && userPhone.isNotEmpty;
      final hasPhoneInAddress =
          state.deliveryAddress.contains('Phone:') ||
          state.deliveryAddress.contains('هاتف:');

      if (!hasPhoneInProfile && !hasPhoneInAddress) {
        final phoneEntered = await _showMissingPhoneDialog();
        if (phoneEntered == null || phoneEntered.trim().isEmpty) {
          return;
        }
        if (!mounted) return;
        await context.read<AuthCubit>().updateUserPhone(phoneEntered.trim());
      }

      if (!mounted) return;
      final success = await cubit.placeOrder();

      if (success && mounted) {
        // Clear cart immediately — order is now in the system
        context.read<CartCubit>().clearCart();

        // For card payments, route to the CyberSource payment screen
        if (cubit.state.paymentMethod == PaymentMethodType.card) {
          final orderId = cubit.state.submittedOrderId;
          if (orderId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Order ID missing. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => CardPaymentScreen(
                orderId: orderId,
                amount: cubit.state.total,
              ),
            ),
          );
          return;
        }

        // Show success dialog for cash/wallet payments
        final orderId = cubit.state.submittedOrderId ?? '';
        final shortOrderId = orderId.length > 8
            ? orderId.substring(0, 8).toUpperCase()
            : orderId.toUpperCase();

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            final isDarkDialog = Theme.of(dialogContext).brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor: isDarkDialog ? const Color(0xFF181B26) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: isDarkDialog
                    ? const BorderSide(color: Color(0xFF2A2F40))
                    : BorderSide.none,
              ),
              title: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(dialogContext)!.orderPlaced,
                      style: TextStyle(
                        color: isDarkDialog ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(
                      dialogContext,
                    )!.orderIdValue(shortOrderId),
                    style: TextStyle(
                      color: isDarkDialog ? const Color(0xFF94A3B8) : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _estimateDeliveryTime(cubit.state),
                    style: TextStyle(
                      color: isDarkDialog ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(); // Close dialog
                    Navigator.of(context).pop(); // Close checkout screen
                  },
                  child: Text(
                    AppLocalizations.of(dialogContext)!.ok,
                    style: TextStyle(
                      color: isDarkDialog ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(); // Close dialog
                    // Replace checkout screen with order tracking
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => OrderTrackingScreen(
                          orderId: cubit.state.submittedOrderId!,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF35535),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.trackOrder,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      } else if (!success && mounted) {
        // Show error snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cubit.state.failure?.message ??
                  AppLocalizations.of(context)!.failedToPlaceOrder,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingOrder = false;
        });
      }
    }
  }

  String _estimateDeliveryTime(CheckoutState state) {
    final restaurant = state.restaurant;
    if (restaurant == null ||
        state.deliveryLat == 0.0 ||
        state.deliveryLng == 0.0) {
      return AppLocalizations.of(context)!.estimatedDelivery3045Minutes;
    }

    const dist = Distance();
    final meters = dist.as(
      LengthUnit.Meter,
      LatLng(restaurant.latitude, restaurant.longitude),
      LatLng(state.deliveryLat, state.deliveryLng),
    );

    // Clamp delivery distance to restaurant's delivery radius or 15 km limit to handle mock coordinate testing gracefully
    final maxRadius = (restaurant.deliveryRadiusKm > 0)
        ? restaurant.deliveryRadiusKm
        : 15.0;
    final km = (meters / 1000).clamp(0.0, maxRadius);

    // Prep time (restaurant's own estimate) + delivery time (~40 km/h, x1.3 road factor)
    final isQuickService =
        restaurant.vendorType == VendorType.restaurant ||
        restaurant.vendorType == VendorType.pharmacy ||
        restaurant.vendorType == VendorType.supermarket ||
        restaurant.vendorType == VendorType.bookstore ||
        restaurant.vendorType == VendorType.meatAndProteins;

    int prepMin = restaurant.deliveryTimeMin;
    if (prepMin <= 0) {
      prepMin = 20;
    } else if (isQuickService && prepMin > 60) {
      prepMin = 60;
    }

    final deliveryMin = ((km * 1.3) / 40 * 60).ceil();
    final totalMin = prepMin + deliveryMin;
    final totalMax = totalMin + 15;

    return AppLocalizations.of(context)!.estimatedMinutes(totalMin, totalMax);
  }
}

class DashedDivider extends StatelessWidget {
  final double height;
  final Color color;
  final double dashWidth;
  final double dashSpace;

  const DashedDivider({
    super.key,
    this.height = 1,
    this.color = Colors.grey,
    this.dashWidth = 5,
    this.dashSpace = 3,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: height,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            );
          }),
        );
      },
    );
  }
}
