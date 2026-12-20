import 'package:flutter/material.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:z_speed/features/admin/model/admin_models.dart';
import 'package:z_speed/features/admin/model/admin_theme.dart';
import 'package:z_speed/features/admin/cubit/admin_vendors_cubit.dart';
import 'package:z_speed/features/admin/cubit/admin_vendors_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/features/admin/widgets/admin_dialogs.dart';
import 'package:z_speed/core/errors/failure_localization_ext.dart';
import 'package:z_speed/core/permissions/permission_service.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
import 'package:z_speed/core/widgets/app_spinner_loader.dart';
import 'package:z_speed/features/admin/view/admin_vendor_detail_view.dart';
import 'package:z_speed/features/admin/widgets/admin_add_vendor_sheet.dart';

/// Vendor-management view for the admin panel.
///
/// Theme colors are sourced directly from [AdminTheme].
class AdminVendorsView extends StatelessWidget {
  const AdminVendorsView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminVendorsCubit, AdminVendorsState>(
      builder: (context, state) {
        // Loading state
        if (state.isBusy) {
          return const AppSpinnerLoader();
        }

        // Error state
        if (state.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AdminTheme.errorRed,
                ),
                const SizedBox(height: 16),
                Text(
                  state.failure?.getLocalizedMessage(context) ??
                      'An error occurred',
                  style: TextStyle(color: AdminTheme.textDark, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () =>
                      context.read<AdminVendorsCubit>().loadVendors(),
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: Text(
                    AppLocalizations.of(context)!.retry,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.primaryOrange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }

        // Success state
        final currentUserType =
            context.read<AuthCubit>().state.user?.type ?? UserType.admin;

        return _VendorsContent(
          vendors: state.filteredVendors,
          allVendors: state.vendors,
          currentUserType: currentUserType,
          onUpdateStatus: context.read<AdminVendorsCubit>().updateStatus,
          onDeleteVendor: context.read<AdminVendorsCubit>().deleteVendor,
          onUpdateVendorType: context
              .read<AdminVendorsCubit>()
              .updateVendorType,
          hasMore: state.hasMore,
          isLoadingMore: state.isLoadingMore,
          onLoadMore: () =>
              context.read<AdminVendorsCubit>().loadVendors(isLoadMore: true),
          vendorTypeFilter: state.vendorTypeFilter,
          onVendorTypeFilter: context
              .read<AdminVendorsCubit>()
              .setVendorTypeFilter,
        );
      },
    );
  }
}

/// Internal widget to render vendor list when data is loaded.
class _VendorsContent extends StatefulWidget {
  const _VendorsContent({
    required this.vendors,
    required this.allVendors,
    required this.currentUserType,
    required this.onUpdateStatus,
    required this.onDeleteVendor,
    required this.onUpdateVendorType,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    required this.vendorTypeFilter,
    required this.onVendorTypeFilter,
  });

  final List<AdminVendor> vendors;
  final List<Restaurant> allVendors;
  final UserType currentUserType;
  final Future<void> Function(String vendorId, RestaurantStatus status)
  onUpdateStatus;
  final Future<void> Function(String vendorId) onDeleteVendor;
  final Future<void> Function(String vendorId, VendorType vendorType)
  onUpdateVendorType;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;
  final VendorType? vendorTypeFilter;
  final void Function(VendorType?) onVendorTypeFilter;

  @override
  State<_VendorsContent> createState() => _VendorsContentState();
}

class _VendorsContentState extends State<_VendorsContent> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  RestaurantStatus? _statusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AdminVendor> get _displayVendors {
    var list = widget.vendors;
    if (_statusFilter != null) {
      list = list.where((v) => v.status == _statusFilter).toList();
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((v) {
        final restaurant = widget.allVendors
            .where((r) => r.id == v.id)
            .firstOrNull;
        final nameMatch = v.name.toLowerCase().contains(q);
        final catMatch = v.category.toLowerCase().contains(q);
        final phoneMatch =
            restaurant?.phone.toLowerCase().contains(q) ?? false;
        final addressMatch =
            restaurant?.address.toLowerCase().contains(q) ?? false;
        return nameMatch || catMatch || phoneMatch || addressMatch;
      }).toList();
    }
    return list;
  }

  Color _vendorStatusColor(RestaurantStatus status) {
    switch (status) {
      case RestaurantStatus.active:
        return AdminTheme.successGreen;
      case RestaurantStatus.pending:
        return AdminTheme.warningAmber;
      case RestaurantStatus.suspended:
        return AdminTheme.errorRed;
    }
  }

  IconData _resolveVendorIcon(VendorType type) {
    switch (type) {
      case VendorType.restaurant:
        return Icons.restaurant_rounded;
      case VendorType.supermarket:
        return Icons.shopping_cart_rounded;
      case VendorType.pharmacy:
        return Icons.local_pharmacy_rounded;
      case VendorType.bookstore:
        return Icons.menu_book_rounded;
      case VendorType.homeFurnishing:
        return Icons.chair_rounded;
      case VendorType.meatAndProteins:
        return Icons.restaurant_menu_rounded;
      case VendorType.clothes:
        return Icons.checkroom_rounded;
      case VendorType.buyAndSell:
        return Icons.swap_horiz_rounded;
      case VendorType.electronics:
        return Icons.devices_rounded;
    }
  }

  String _buildDeliveryFeeDescription(
    BuildContext context,
    Restaurant restaurant,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (restaurant.deliveryFeeMode == DeliveryFeeMode.fixed) {
      return l10n.deliveryFeeFixed(restaurant.deliveryFee.toStringAsFixed(0));
    } else {
      if (restaurant.deliveryFeeSubMode == DeliveryFeeSubMode.formula) {
        final formula = restaurant.deliveryFeeFormula ?? {};
        final base = (formula['baseFee'] ?? 15.0).toStringAsFixed(0);
        final perKm = (formula['perKmRate'] ?? formula['perKmFee'] ?? 5.0)
            .toStringAsFixed(0);
        return l10n.deliveryFeeFormula(base, perKm);
      } else {
        final tiers = restaurant.deliveryFeeTiers ?? [];
        return l10n.deliveryFeeTiers(tiers.length.toString());
      }
    }
  }

  String _buildDeliveryZoneBadgeText(
    BuildContext context,
    Restaurant restaurant,
  ) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final radiusStr = '${restaurant.deliveryRadiusKm.toStringAsFixed(0)} km';
    final zonesCount = restaurant.deliveryFeeAreas?.length ?? 0;
    if (zonesCount > 0) {
      return isAr
          ? 'النطاق: $radiusStr (+$zonesCount مناطق)'
          : 'Zone: $radiusStr (+$zonesCount areas)';
    }
    return isAr ? 'النطاق: $radiusStr' : 'Zone: $radiusStr';
  }

  String _getLocalizedStatus(BuildContext context, RestaurantStatus status) {
    final l10n = AppLocalizations.of(context)!;
    switch (status) {
      case RestaurantStatus.active:
        return l10n.active;
      case RestaurantStatus.pending:
        return l10n.pendingVerification;
      case RestaurantStatus.suspended:
        return l10n.suspended;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final displayList = _displayVendors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Top Title & Action Bar ────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      l10n.vendorManagement,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textDark,
                        letterSpacing: -0.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTheme.primaryOrange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AdminTheme.primaryOrange.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '${displayList.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.primaryOrange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.refreshTooltip,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  color: AdminTheme.textMedium,
                  onPressed: () =>
                      context.read<AdminVendorsCubit>().loadVendors(),
                ),
                if (PermissionService.canEditVendor(widget.currentUserType)) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => showAddVendorSheet(context),
                    icon: const Icon(
                      Icons.add_business_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      l10n.addVendor,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.primaryOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // ── Search & Status Filters ───────────────────────────────────
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 700;
            return isNarrow
                ? Column(
                    children: [
                      _buildSearchField(l10n),
                      const SizedBox(height: 10),
                      _buildStatusFilterRow(l10n),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: _buildSearchField(l10n)),
                      const SizedBox(width: 12),
                      _buildStatusFilterRow(l10n),
                    ],
                  );
          },
        ),
        const SizedBox(height: 12),

        // ── Category / Vendor Type Filter Chips ───────────────────────
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _VendorFilterChip(
                icon: Icons.apps_rounded,
                label: l10n.allFilter,
                selected: widget.vendorTypeFilter == null,
                onTap: () => widget.onVendorTypeFilter(null),
              ),
              const SizedBox(width: 8),
              for (final type in VendorType.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _VendorFilterChip(
                    icon: _resolveVendorIcon(type),
                    label: type.getLocalizedLabel(l10n),
                    selected: widget.vendorTypeFilter == type,
                    onTap: () => widget.onVendorTypeFilter(type),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Main Content Data Container ───────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: AdminTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminTheme.borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: AdminTheme.isDark ? 0.25 : 0.04,
                ),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Table Header on Desktop
              LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 768;
                  if (isMobile) return const SizedBox.shrink();

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTheme.backgroundWhite.withValues(alpha: 0.6),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: AdminTheme.borderColor,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 60), // Avatar width + spacing
                        Expanded(
                          flex: 3,
                          child: Text(
                            l10n.vendorsTab.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textLight,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'DELIVERY & COVERAGE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textLight,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'WALLET BALANCE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textLight,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 320,
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              'STATUS & ACTIONS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AdminTheme.textLight,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              // Rows
              if (displayList.isEmpty)
                _buildEmptyState(context, l10n)
              else
                ...displayList.asMap().entries.map((entry) {
                  final index = entry.key;
                  final vendor = entry.value;
                  final statusColor = _vendorStatusColor(vendor.status);
                  final restaurant = widget.allVendors.firstWhere(
                    (r) => r.id == vendor.id,
                  );
                  final isLast =
                      index == displayList.length - 1 && !widget.hasMore;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isMobile = constraints.maxWidth < 768;
                      if (isMobile) {
                        return _buildMobileVendorCard(
                          vendor,
                          restaurant,
                          statusColor,
                          context,
                          showBottomDivider: !isLast,
                        );
                      }
                      return _buildDesktopVendorRow(
                        vendor,
                        restaurant,
                        statusColor,
                        context,
                        showBottomDivider: !isLast,
                      );
                    },
                  );
                }),

              if (widget.hasMore && displayList.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: widget.isLoadingMore
                      ? const CircularProgressIndicator()
                      : TextButton(
                          onPressed: widget.onLoadMore,
                          style: TextButton.styleFrom(
                            foregroundColor: AdminTheme.primaryOrange,
                          ),
                          child: Text(l10n.loadMore),
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(AppLocalizations l10n) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: AdminTheme.textLight),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: TextStyle(fontSize: 14, color: AdminTheme.textDark),
              decoration: InputDecoration(
                hintText: l10n.searchByNameEmailPhone,
                hintStyle: TextStyle(fontSize: 13, color: AdminTheme.textLight),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: AdminTheme.textLight,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterRow(AppLocalizations l10n) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStatusPill(
            label: l10n.allFilter,
            status: null,
            color: AdminTheme.primaryOrange,
          ),
          const SizedBox(width: 6),
          _buildStatusPill(
            label: l10n.active,
            status: RestaurantStatus.active,
            color: AdminTheme.successGreen,
          ),
          const SizedBox(width: 6),
          _buildStatusPill(
            label: l10n.pendingVerification,
            status: RestaurantStatus.pending,
            color: AdminTheme.warningAmber,
          ),
          const SizedBox(width: 6),
          _buildStatusPill(
            label: l10n.suspended,
            status: RestaurantStatus.suspended,
            color: AdminTheme.errorRed,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill({
    required String label,
    required RestaurantStatus? status,
    required Color color,
  }) {
    final isSelected = _statusFilter == status;
    return InkWell(
      onTap: () => setState(() => _statusFilter = status),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : AdminTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : AdminTheme.borderColor,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : AdminTheme.textMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminTheme.primaryOrange.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.store_outlined,
                size: 44,
                color: AdminTheme.primaryOrange,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.noVendorsFound,
              style: TextStyle(
                color: AdminTheme.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_searchQuery.isNotEmpty || _statusFilter != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _searchController.clear();
                    _statusFilter = null;
                  });
                },
                child: const Text('Reset filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRowActionButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          hoverColor: color.withValues(alpha: 0.12),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AdminTheme.backgroundWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AdminTheme.borderColor.withValues(alpha: 0.8),
                width: 1,
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                color: color,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Mobile card layout ─────────────────────────────────────────────

  Widget _buildMobileVendorCard(
    AdminVendor vendor,
    Restaurant restaurant,
    Color statusColor,
    BuildContext context, {
    required bool showBottomDivider,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: showBottomDivider
            ? Border(
                bottom: BorderSide(
                  color: AdminTheme.borderColor.withValues(alpha: 0.6),
                  width: 1,
                ),
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<AdminVendorsCubit>(),
                  child: AdminVendorDetailView(restaurant: restaurant),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Header (Avatar, Name, Category) & Wallet Balance
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: [
                            AdminTheme.primaryOrange,
                            AdminTheme.accentOrange,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Icon(
                          _resolveVendorIcon(restaurant.vendorType),
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Name & Category
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vendor.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${vendor.vendorType.getLocalizedLabel(AppLocalizations.of(context)!)} • ${vendor.category}',
                            style: TextStyle(
                              fontSize: 11,
                              color: AdminTheme.textMedium,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Wallet Balance
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${restaurant.walletBalance.toStringAsFixed(0)} EGP',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: restaurant.walletBalance >= 0
                                ? AdminTheme.successGreen
                                : AdminTheme.errorRed,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppLocalizations.of(context)!.walletBalanceLabel,
                          style: TextStyle(
                            fontSize: 10,
                            color: AdminTheme.textLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Row 2: Badges (Status, Rating, Priority, Delivery Fee, Zone)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Status Badge
                    InkWell(
                      onTap: PermissionService.canEditVendor(
                        widget.currentUserType,
                      )
                          ? () async {
                              final newStatus =
                                  await AdminDialogs.pickVendorStatus(
                                context,
                                currentStatus: vendor.status,
                              );
                              if (newStatus != null && context.mounted) {
                                await widget.onUpdateStatus(
                                  vendor.id,
                                  newStatus,
                                );
                              }
                            }
                          : null,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _getLocalizedStatus(
                                context,
                                vendor.status,
                              ).toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 9,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.warningAmber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AdminTheme.warningAmber.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AdminTheme.warningAmber,
                            size: 12,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            vendor.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminTheme.warningAmber,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Priority Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.primaryOrange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              AdminTheme.primaryOrange.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: AdminTheme.primaryOrange,
                            size: 12,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Priority: ${restaurant.priority}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminTheme.primaryOrange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Delivery Fee Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.infoBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_shipping_outlined,
                            color: AdminTheme.infoBlue,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _buildDeliveryFeeDescription(context, restaurant),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminTheme.infoBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Delivery Zone Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.primaryOrange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.radar,
                            color: AdminTheme.primaryOrange,
                            size: 12,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _buildDeliveryZoneBadgeText(context, restaurant),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AdminTheme.primaryOrange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: AdminTheme.borderColor.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),

                // Row 3: Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showVendorWalletAdjustmentDialog(
                        context,
                        restaurant,
                      ),
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 14,
                        color: AdminTheme.primaryOrange,
                      ),
                      label: Text(
                        AppLocalizations.of(context)!.adjustBalance,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminTheme.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color:
                              AdminTheme.primaryOrange.withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _buildRowActionButton(
                          tooltip: 'Set Priority (${restaurant.priority})',
                          icon: Icons.star_rate_rounded,
                          color: const Color(0xFFFFB800),
                          onPressed: () =>
                              _showPriorityDialog(context, restaurant),
                        ),
                        const SizedBox(width: 6),
                        _buildRowActionButton(
                          tooltip: 'Change category',
                          icon: Icons.category_outlined,
                          color: AdminTheme.infoBlue,
                          onPressed: () =>
                              _showChangeTypeDialog(context, vendor),
                        ),
                        if (PermissionService.canEditVendor(
                          widget.currentUserType,
                        )) ...[
                          const SizedBox(width: 6),
                          _buildRowActionButton(
                            tooltip: 'Edit Details',
                            icon: Icons.edit_outlined,
                            color: AdminTheme.primaryOrange,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: context.read<AdminVendorsCubit>(),
                                    child: AdminVendorDetailView(
                                      restaurant: restaurant,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        if (PermissionService.canDeleteVendor(
                          widget.currentUserType,
                        )) ...[
                          const SizedBox(width: 6),
                          _buildRowActionButton(
                            tooltip: 'Delete Vendor',
                            icon: Icons.delete_outline,
                            color: AdminTheme.errorRed,
                            onPressed: () =>
                                _confirmDeleteVendor(context, vendor),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Desktop row layout ─────────────────────────────────────────────

  Widget _buildDesktopVendorRow(
    AdminVendor vendor,
    Restaurant restaurant,
    Color statusColor,
    BuildContext context, {
    required bool showBottomDivider,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: showBottomDivider
            ? Border(
                bottom: BorderSide(
                  color: AdminTheme.borderColor.withValues(alpha: 0.6),
                  width: 1,
                ),
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<AdminVendorsCubit>(),
                  child: AdminVendorDetailView(restaurant: restaurant),
                ),
              ),
            );
          },
          hoverColor: AdminTheme.primaryOrange.withValues(alpha: 0.03),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                // ── Vendor Avatar ────────────────────────────────────
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [
                        AdminTheme.primaryOrange,
                        AdminTheme.accentOrange,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AdminTheme.primaryOrange.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      _resolveVendorIcon(restaurant.vendorType),
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // ── Vendor Info (flex: 3) ────────────────────────────
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${vendor.vendorType.getLocalizedLabel(AppLocalizations.of(context)!)} • ${vendor.category}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AdminTheme.textMedium,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Rating Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AdminTheme.warningAmber.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AdminTheme.warningAmber.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: AdminTheme.warningAmber,
                                  size: 13,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  vendor.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminTheme.warningAmber,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Priority Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AdminTheme.primaryOrange.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AdminTheme.primaryOrange.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.trending_up_rounded,
                                  color: AdminTheme.primaryOrange,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Priority: ${restaurant.priority}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AdminTheme.primaryOrange,
                                    fontWeight: FontWeight.w700,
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

                // ── Delivery Info (flex: 2) ──────────────────────────
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_shipping_outlined,
                            size: 14,
                            color: AdminTheme.textMedium,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _buildDeliveryFeeDescription(context, restaurant),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AdminTheme.textDark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.radar_rounded,
                            size: 14,
                            color: AdminTheme.primaryOrange,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _buildDeliveryZoneBadgeText(context, restaurant),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminTheme.primaryOrange,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Wallet Balance (flex: 2) ─────────────────────────
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 15,
                            color: restaurant.walletBalance >= 0
                                ? AdminTheme.successGreen
                                : AdminTheme.errorRed,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${restaurant.walletBalance.toStringAsFixed(2)} EGP',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: restaurant.walletBalance >= 0
                                  ? AdminTheme.successGreen
                                  : AdminTheme.errorRed,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppLocalizations.of(context)!.walletBalanceLabel,
                        style: TextStyle(
                          fontSize: 11,
                          color: AdminTheme.textLight,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Status & Action Buttons ──────────────────────────
                SizedBox(
                  width: 320,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                      // Status Pill
                      InkWell(
                        onTap: PermissionService.canEditVendor(
                          widget.currentUserType,
                        )
                            ? () async {
                                final newStatus =
                                    await AdminDialogs.pickVendorStatus(
                                  context,
                                  currentStatus: vendor.status,
                                );
                                if (newStatus != null && context.mounted) {
                                  await widget.onUpdateStatus(
                                    vendor.id,
                                    newStatus,
                                  );
                                }
                              }
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _getLocalizedStatus(
                                  context,
                                  vendor.status,
                                ).toUpperCase(),
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              if (PermissionService.canEditVendor(
                                widget.currentUserType,
                              )) ...[
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 14,
                                  color: statusColor,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Action Button 1: Adjust Wallet
                      _buildRowActionButton(
                        tooltip: AppLocalizations.of(context)!.adjustBalance,
                        icon: Icons.account_balance_wallet_outlined,
                        color: AdminTheme.successGreen,
                        onPressed: () => _showVendorWalletAdjustmentDialog(
                          context,
                          restaurant,
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Action Button 2: Priority
                      _buildRowActionButton(
                        tooltip: 'Set Priority (${restaurant.priority})',
                        icon: Icons.star_rate_rounded,
                        color: const Color(0xFFFFB800),
                        onPressed: () =>
                            _showPriorityDialog(context, restaurant),
                      ),
                      const SizedBox(width: 6),

                      // Action Button 3: Change Category
                      _buildRowActionButton(
                        tooltip: 'Change Category',
                        icon: Icons.category_outlined,
                        color: AdminTheme.infoBlue,
                        onPressed: () =>
                            _showChangeTypeDialog(context, vendor),
                      ),
                      const SizedBox(width: 6),

                      // Action Button 4: Edit Details
                      if (PermissionService.canEditVendor(
                        widget.currentUserType,
                      )) ...[
                        _buildRowActionButton(
                          tooltip: 'Edit Details',
                          icon: Icons.edit_outlined,
                          color: AdminTheme.primaryOrange,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BlocProvider.value(
                                  value: context.read<AdminVendorsCubit>(),
                                  child: AdminVendorDetailView(
                                    restaurant: restaurant,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                      ],

                      // Action Button 5: Delete
                      if (PermissionService.canDeleteVendor(
                        widget.currentUserType,
                      ))
                        _buildRowActionButton(
                          tooltip: 'Delete Vendor',
                          icon: Icons.delete_outline_rounded,
                          color: AdminTheme.errorRed,
                          onPressed: () =>
                              _confirmDeleteVendor(context, vendor),
                        ),
                    ],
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

  void _showChangeTypeDialog(BuildContext context, AdminVendor vendor) async {
    final picked = await showDialog<VendorType>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(AppLocalizations.of(context)!.changeVendorType),
        children: VendorType.values.map((type) {
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(type),
            child: Row(
              children: [
                if (type == vendor.vendorType)
                  const Icon(Icons.check, size: 16, color: Colors.green)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(type.label),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (picked != null && picked != vendor.vendorType && context.mounted) {
      await widget.onUpdateVendorType(vendor.id, picked);
    }
  }

  void _showPriorityDialog(BuildContext context, Restaurant restaurant) {
    final priorityCtrl = TextEditingController(
      text: restaurant.priority.toString(),
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Set Vendor Priority: ${restaurant.name}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Higher priority scores show up first in recommended products feeds (e.g. 100 > 10 > 0).',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priorityCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Priority Score',
                  hintText: 'e.g. 100',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter priority';
                  }
                  if (int.tryParse(val.trim()) == null) {
                    return 'Enter a valid integer';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final newPriority = int.parse(priorityCtrl.text.trim());
                Navigator.pop(dialogCtx);
                await context.read<AdminVendorsCubit>().updateVendorPriority(
                  restaurant.id,
                  newPriority,
                );
              }
            },
            child: const Text('Save Priority'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteVendor(BuildContext context, AdminVendor vendor) async {
    final confirmed = await AdminDialogs.confirmDelete(
      context,
      itemType: 'Vendor',
      itemName: vendor.name,
    );
    if (confirmed && context.mounted) {
      await widget.onDeleteVendor(vendor.id);
    }
  }

  void _showVendorWalletAdjustmentDialog(
    BuildContext context,
    Restaurant restaurant,
  ) {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Adjust Wallet: ${restaurant.name}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (EGP)',
                  hintText: 'e.g. 100 or -100',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter amount';
                  }
                  if (double.tryParse(val.trim()) == null) {
                    return 'Invalid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description / Reason',
                  hintText: 'e.g. Manual payout / adjustment settlement',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter description';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final amount = double.parse(amountCtrl.text.trim());
                final desc = descCtrl.text.trim();

                final vendorsCubit = context.read<AdminVendorsCubit>();
                Navigator.pop(dialogCtx);

                await vendorsCubit.adjustVendorWallet(
                  restaurant.id,
                  amount,
                  desc,
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Wallet adjusted successfully by $amount EGP',
                      ),
                      backgroundColor: AdminTheme.successGreen,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.primaryOrange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _VendorFilterChip extends StatelessWidget {
  const _VendorFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AdminTheme.primaryOrange : AdminTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AdminTheme.primaryOrange : AdminTheme.borderColor,
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AdminTheme.primaryOrange.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected
                    ? Colors.white
                    : (AdminTheme.isDark
                        ? const Color(0xFFCBD5E1)
                        : AdminTheme.textMedium),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected
                    ? Colors.white
                    : (AdminTheme.isDark
                        ? const Color(0xFFE2E8F0)
                        : AdminTheme.textDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
