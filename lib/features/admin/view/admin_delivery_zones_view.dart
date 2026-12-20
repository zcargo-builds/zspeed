import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:z_speed/core/widgets/app_spinner_loader.dart';
import 'package:z_speed/core/services/routing_config.dart';
import 'package:z_speed/core/services/routing_service.dart';
import 'package:z_speed/features/admin/cubit/admin_settings_cubit.dart';
import 'package:z_speed/features/admin/cubit/admin_settings_state.dart';
import 'package:z_speed/features/admin/cubit/admin_vendors_cubit.dart';
import 'package:z_speed/features/admin/model/admin_models.dart';
import 'package:z_speed/features/admin/model/admin_theme.dart';
import 'package:z_speed/features/admin/view/admin_vendor_detail_view.dart';
import 'package:z_speed/features/restaurant/widgets/polygon_zone_map_editor.dart';
import 'package:z_speed/features/restaurant/widgets/vendor_delivery_zones_editor.dart';

/// Interactive Delivery Zones Tab for Admin Panel.
///
/// Displays:
/// 1. Interactive Map showing all existing vendors, their custom/circular delivery zones,
///    and the global app delivery zones (`appDeliveryAreas`).
/// 2. Vendor directory & filter panel to inspect, focus, or edit any vendor's delivery zone,
///    as well as configure the global app delivery coverage.
class AdminDeliveryZonesView extends StatefulWidget {
  const AdminDeliveryZonesView({super.key});

  @override
  State<AdminDeliveryZonesView> createState() => _AdminDeliveryZonesViewState();
}

class _AdminDeliveryZonesViewState extends State<AdminDeliveryZonesView> {
  final MapController _mapController = MapController();
  final TextEditingController _vendorSearchCtrl = TextEditingController();
  final TextEditingController _mapSearchCtrl = TextEditingController();

  List<Restaurant> _allVendors = [];
  bool _isLoadingVendors = true;
  String? _selectedVendorId;
  bool _showAppGlobalZones = true;
  bool _showAllVendorZones = true;
  bool _onlyWithCoordinates = false;
  String _searchQuery = '';

  // Map place search state
  List<Map<String, dynamic>> _placeResults = const [];
  bool _isSearchingPlace = false;
  Timer? _debounce;

  static const List<Color> _vendorPalette = [
    Color(0xFF2563EB), // Blue
    Color(0xFF7C3AED), // Purple
    Color(0xFF059669), // Emerald
    Color(0xFFD97706), // Amber
    Color(0xFFDB2777), // Pink
    Color(0xFF0891B2), // Cyan
    Color(0xFF4F46E5), // Indigo
    Color(0xFF65A30D), // Lime
  ];

  @override
  void initState() {
    super.initState();
    _fetchAllVendors();
  }

  @override
  void dispose() {
    _vendorSearchCtrl.dispose();
    _mapSearchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetchAllVendors() async {
    setState(() => _isLoadingVendors = true);
    try {
      final snap = await FirebaseFirestore.instance.collection('vendors').get();
      if (!mounted) return;
      final list = snap.docs
          .map((doc) => Restaurant.fromMap(doc.data(), doc.id))
          .toList();
      setState(() {
        _allVendors = list;
        _isLoadingVendors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingVendors = false);
    }
  }

  Color _colorForVendor(int index) {
    return _vendorPalette[index % _vendorPalette.length];
  }

  bool _hasValidCoords(Restaurant r) {
    return r.latitude != 0.0 || r.longitude != 0.0;
  }

  List<Restaurant> get _filteredVendors {
    return _allVendors.where((v) {
      if (_onlyWithCoordinates &&
          !_hasValidCoords(v) &&
          (v.deliveryFeeAreas?.isEmpty ?? true)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = v.name.toLowerCase().contains(q);
        final matchAddress = v.address.toLowerCase().contains(q);
        return matchName || matchAddress;
      }
      return true;
    }).toList();
  }

  Restaurant? get _selectedVendor {
    if (_selectedVendorId == null) return null;
    for (final v in _allVendors) {
      if (v.id == _selectedVendorId) return v;
    }
    return null;
  }

  void _focusVendorOnMap(Restaurant vendor) {
    setState(() {
      _selectedVendorId = vendor.id;
    });

    if (_hasValidCoords(vendor)) {
      _mapController.move(LatLng(vendor.latitude, vendor.longitude), 13.0);
      return;
    }

    // If vendor has polygon or circular areas, move to the first one
    final areas = vendor.deliveryFeeAreas ?? [];
    for (final area in areas) {
      final pts = parsePolygonPoints(area['polygon']);
      if (pts.isNotEmpty) {
        _mapController.move(pts.first, 13.0);
        return;
      }
      final cLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
      final cLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
      if (cLat != 0.0 || cLng != 0.0) {
        _mapController.move(LatLng(cLat, cLng), 13.0);
        return;
      }
    }
  }

  Future<void> _openVendorDetailEditor(Restaurant vendor) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AdminVendorsCubit>(),
          child: AdminVendorDetailView(restaurant: vendor),
        ),
      ),
    );
    await _fetchAllVendors();
  }

  Future<void> _openVendorPolygonEditorDirect(Restaurant vendor) async {
    final initialCenter = _hasValidCoords(vendor)
        ? LatLng(vendor.latitude, vendor.longitude)
        : const LatLng(30.0444, 31.2357);

    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (_) => PolygonZoneMapEditor(
          initialAreas: vendor.deliveryFeeAreas ?? const [],
          initialCenter: initialCenter,
        ),
      ),
    );

    if (result != null && mounted) {
      final updated = vendor.copyWith(deliveryFeeAreas: result);
      await context.read<AdminVendorsCubit>().updateVendor(updated);
      await _fetchAllVendors();
    }
  }

  Future<void> _openGlobalAppPolygonEditor(
    List<Map<String, dynamic>> currentAppAreas,
  ) async {
    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (_) => PolygonZoneMapEditor(
          initialAreas: currentAppAreas,
          initialCenter: const LatLng(30.0444, 31.2357),
        ),
      ),
    );

    if (result != null && mounted) {
      await context.read<AdminSettingsCubit>().updateAppDeliveryAreas(result);
    }
  }

  void _showGlobalZonesBottomSheet(
    BuildContext context,
    List<Map<String, dynamic>> currentAppAreas,
  ) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          builder: (_, scrollController) {
            return BlocBuilder<AdminSettingsCubit, AdminSettingsState>(
              bloc: context.read<AdminSettingsCubit>(),
              builder: (ctx, settingsState) {
                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isAr
                                ? 'إدارة مجال التوصيل العام للتطبيق'
                                : 'Manage Global App Delivery Zones',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textDark,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      VendorDeliveryZonesEditor(
                        customAreas: settingsState.appDeliveryAreas,
                        vendorLatitude: 30.0444,
                        vendorLongitude: 31.2357,
                        onAreasChanged: (areas) {
                          context
                              .read<AdminSettingsCubit>()
                              .updateAppDeliveryAreas(areas);
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _onMapPlaceSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() => _placeResults = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 380), () async {
      setState(() => _isSearchingPlace = true);
      try {
        final results = await RoutingService.instance.autocomplete(
          query.trim(),
          limit: 5,
        );
        if (!mounted) return;
        setState(() {
          _placeResults = results
              .map(
                (r) => {
                  'lat': r.lat,
                  'lon': r.lon,
                  'display_name': r.displayName,
                },
              )
              .toList();
          _isSearchingPlace = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _isSearchingPlace = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<AdminSettingsCubit, AdminSettingsState>(
      builder: (context, settingsState) {
        final appAreas = settingsState.appDeliveryAreas;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Header & Quick Actions ─────────────────────────────
            _buildTopHeader(context, isAr, appAreas),
            const SizedBox(height: 16),

            // ── Main Content: Map + Vendors Panel ──────────────────────
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Interactive Map (Left/Start 65%)
                        Expanded(
                          flex: 13,
                          child: _buildInteractiveMapCard(
                            context,
                            isAr,
                            appAreas,
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Vendors & Zones Sidebar (Right/End 35%)
                        Expanded(
                          flex: 7,
                          child: _buildVendorsSidebarCard(
                            context,
                            isAr,
                            appAreas,
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        Expanded(
                          flex: 6,
                          child: _buildInteractiveMapCard(
                            context,
                            isAr,
                            appAreas,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          flex: 5,
                          child: _buildVendorsSidebarCard(
                            context,
                            isAr,
                            appAreas,
                          ),
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopHeader(
    BuildContext context,
    bool isAr,
    List<Map<String, dynamic>> appAreas,
  ) {
    final activeVendorsWithZones = _allVendors
        .where(
          (v) =>
              _hasValidCoords(v) ||
              (v.deliveryFeeAreas != null && v.deliveryFeeAreas!.isNotEmpty),
        )
        .length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AdminTheme.primaryOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  color: AdminTheme.primaryOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr
                        ? 'خريطة نطاق التوصيل والمتاجر التفاعلية'
                        : 'Interactive Delivery Coverage & Vendors Map',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAr
                        ? 'المتاجر المسجلة: ${_allVendors.length} • المتاجر ذات نطاق التوصيل: $activeVendorsWithZones • مناطق التطبيق العامة: ${appAreas.length}'
                        : 'Total Vendors: ${_allVendors.length} • With Coverage: $activeVendorsWithZones • Global App Zones: ${appAreas.length}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AdminTheme.textMedium,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _fetchAllVendors,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(isAr ? 'تحديث الخريطة' : 'Refresh'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminTheme.textDark,
                  side: BorderSide(color: AdminTheme.borderColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openGlobalAppPolygonEditor(appAreas),
                icon: const Icon(Icons.draw_rounded, size: 16),
                label: Text(
                  isAr
                      ? 'رسم نطاق التوصيل العام للتطبيق'
                      : 'Draw Global App Zone',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.primaryOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showGlobalZonesBottomSheet(context, appAreas),
                icon: const Icon(Icons.layers_outlined, size: 16),
                label: Text(
                  isAr
                      ? 'قائمة مناطق التطبيق (${appAreas.length})'
                      : 'App Zones (${appAreas.length})',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminTheme.primaryOrange,
                  side: BorderSide(
                    color: AdminTheme.primaryOrange.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveMapCard(
    BuildContext context,
    bool isAr,
    List<Map<String, dynamic>> appAreas,
  ) {
    final polygons = <Polygon>[];
    final circles = <CircleMarker>[];
    final markers = <Marker>[];

    // 1. Global App Delivery Zones (Coral #F35535)
    if (_showAppGlobalZones) {
      for (final area in appAreas) {
        final pts = parsePolygonPoints(area['polygon']);
        if (pts.length >= 3) {
          polygons.add(
            Polygon(
              points: pts,
              color: const Color(0xFFF35535).withValues(alpha: 0.18),
              borderColor: const Color(0xFFD83B1A),
              borderStrokeWidth: 2.5,
              label:
                  (isAr
                      ? (area['nameAr'] as String?)
                      : (area['name'] as String?)) ??
                  (area['name'] as String?) ??
                  '',
              labelStyle: const TextStyle(
                color: Color(0xFF9A1B05),
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          );
        } else {
          final cLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
          final cLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
          final rKm = (area['radiusKm'] as num?)?.toDouble() ?? 5.0;
          if (cLat != 0.0 || cLng != 0.0) {
            circles.add(
              CircleMarker(
                point: LatLng(cLat, cLng),
                radius: rKm * 1000,
                useRadiusInMeter: true,
                color: const Color(0xFFF35535).withValues(alpha: 0.16),
                borderColor: const Color(0xFFD83B1A),
                borderStrokeWidth: 2.5,
              ),
            );
          }
        }
      }
    }

    // 2. Vendor Delivery Zones + Vendor Markers
    for (int i = 0; i < _allVendors.length; i++) {
      final v = _allVendors[i];
      final isSelected = v.id == _selectedVendorId;
      final shouldRenderZones =
          isSelected || (_showAllVendorZones && _selectedVendorId == null);
      final vendorColor = _colorForVendor(i);

      if (shouldRenderZones) {
        final areas = v.deliveryFeeAreas ?? [];
        if (areas.isNotEmpty) {
          for (final area in areas) {
            final pts = parsePolygonPoints(area['polygon']);
            if (pts.length >= 3) {
              polygons.add(
                Polygon(
                  points: pts,
                  color: vendorColor.withValues(
                    alpha: isSelected ? 0.28 : 0.14,
                  ),
                  borderColor: vendorColor,
                  borderStrokeWidth: isSelected ? 3.0 : 1.8,
                  label: '${v.name} - ${area['name'] ?? ''}',
                  labelStyle: TextStyle(
                    color: vendorColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              );
            } else {
              final cLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
              final cLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
              final rKm = (area['radiusKm'] as num?)?.toDouble() ?? 5.0;
              if (cLat != 0.0 || cLng != 0.0) {
                circles.add(
                  CircleMarker(
                    point: LatLng(cLat, cLng),
                    radius: rKm * 1000,
                    useRadiusInMeter: true,
                    color: vendorColor.withValues(
                      alpha: isSelected ? 0.25 : 0.12,
                    ),
                    borderColor: vendorColor,
                    borderStrokeWidth: isSelected ? 2.8 : 1.6,
                  ),
                );
              }
            }
          }
        } else if (_hasValidCoords(v) && v.deliveryRadiusKm > 0) {
          circles.add(
            CircleMarker(
              point: LatLng(v.latitude, v.longitude),
              radius: v.deliveryRadiusKm * 1000,
              useRadiusInMeter: true,
              color: vendorColor.withValues(alpha: isSelected ? 0.24 : 0.10),
              borderColor: vendorColor,
              borderStrokeWidth: isSelected ? 2.8 : 1.5,
            ),
          );
        }
      }

      // Vendor Pin Marker
      if (_hasValidCoords(v)) {
        markers.add(
          Marker(
            point: LatLng(v.latitude, v.longitude),
            width: isSelected ? 170 : 130,
            height: isSelected ? 68 : 54,
            child: GestureDetector(
              onTap: () => _focusVendorOnMap(v),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF0F172A)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: vendorColor,
                        width: isSelected ? 2 : 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      v.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSelected ? 11 : 10,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    width: isSelected ? 32 : 26,
                    height: isSelected ? 32 : 26,
                    decoration: BoxDecoration(
                      color: vendorColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: vendorColor.withValues(alpha: 0.45),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      size: isSelected ? 17 : 14,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(30.0444, 31.2357),
              initialZoom: 11.2,
              onTap: (_, _) {
                if (_placeResults.isNotEmpty) {
                  setState(() => _placeResults = const []);
                }
              },
            ),
            children: [
              RoutingConfig.tileLayer(context),
              if (circles.isNotEmpty) CircleLayer(circles: circles),
              if (polygons.isNotEmpty) PolygonLayer(polygons: polygons),
              if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ],
          ),

          // ── Floating Top Controls (Map Search + Layer Toggles) ──────
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Place search box
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: AdminTheme.surfaceWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AdminTheme.borderColor,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: AdminTheme.isDark ? 0.35 : 0.1,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _mapSearchCtrl,
                          onChanged: _onMapPlaceSearchChanged,
                          style: TextStyle(
                            fontSize: 13,
                            color: AdminTheme.textDark,
                          ),
                          decoration: InputDecoration(
                            hintText: isAr
                                ? 'ابحث عن مدينة أو منطقة على الخريطة...'
                                : 'Search city or district on map...',
                            hintStyle: TextStyle(
                              fontSize: 12.5,
                              color: AdminTheme.textLight,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AdminTheme.primaryOrange,
                              size: 20,
                            ),
                            suffixIcon: _isSearchingPlace
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AdminTheme.primaryOrange,
                                      ),
                                    ),
                                  )
                                : (_mapSearchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: Icon(
                                            Icons.clear,
                                            size: 18,
                                            color: AdminTheme.textLight,
                                          ),
                                          onPressed: () {
                                            _mapSearchCtrl.clear();
                                            setState(
                                              () => _placeResults = const [],
                                            );
                                          },
                                        )
                                      : null),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Show all vendors reset button
                    if (_selectedVendorId != null)
                      ElevatedButton.icon(
                        onPressed: () =>
                            setState(() => _selectedVendorId = null),
                        icon: const Icon(Icons.visibility_rounded, size: 16),
                        label: Text(
                          isAr ? 'إظهار الكل' : 'Show All',
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminTheme.isDark
                              ? const Color(0xFF222636)
                              : const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          side: BorderSide(color: AdminTheme.borderColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                  ],
                ),

                // Autocomplete dropdown
                if (_placeResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 200),
                    decoration: BoxDecoration(
                      color: AdminTheme.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AdminTheme.borderColor,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: AdminTheme.isDark ? 0.4 : 0.12,
                          ),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _placeResults.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: AdminTheme.borderColor,
                      ),
                      itemBuilder: (context, idx) {
                        final item = _placeResults[idx];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.place_rounded,
                            color: AdminTheme.primaryOrange,
                            size: 18,
                          ),
                          title: Text(
                            item['display_name']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AdminTheme.textDark,
                            ),
                          ),
                          onTap: () {
                            final lat = double.tryParse(
                              item['lat']?.toString() ?? '',
                            );
                            final lon = double.tryParse(
                              item['lon']?.toString() ?? '',
                            );
                            if (lat != null && lon != null) {
                              _mapController.move(LatLng(lat, lon), 14.0);
                            }
                            setState(() => _placeResults = const []);
                          },
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 8),

                // Layer toggle pills
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildLayerFilterPill(
                      label: isAr
                          ? 'نطاق التوصيل العام للتطبيق'
                          : 'Global App Zone',
                      active: _showAppGlobalZones,
                      color: const Color(0xFFF35535),
                      onTap: () => setState(
                        () => _showAppGlobalZones = !_showAppGlobalZones,
                      ),
                    ),
                    _buildLayerFilterPill(
                      label: isAr ? 'نطاقات جميع المتاجر' : 'All Vendor Zones',
                      active: _showAllVendorZones,
                      color: const Color(0xFF2563EB),
                      onTap: () => setState(() {
                        _showAllVendorZones = !_showAllVendorZones;
                        if (_showAllVendorZones) {
                          _selectedVendorId = null;
                        }
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Selected Vendor Floating Card at Bottom of Map ──────────
          if (_selectedVendor != null)
            Positioned(
              bottom: 14,
              left: 14,
              right: 14,
              child: _buildSelectedVendorOverlayCard(
                context,
                isAr,
                _selectedVendor!,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLayerFilterPill({
    required String label,
    required bool active,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = AdminTheme.isDark;
    return Material(
      color: active
          ? color
          : (isDark
              ? const Color(0xFF181B26).withValues(alpha: 0.95)
              : Colors.white.withValues(alpha: 0.95)),
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? Colors.transparent
                  : (isDark ? const Color(0xFF2A2F40) : const Color(0xFFE2E8F0)),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 15,
                color: active ? Colors.white : color,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AdminTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedVendorOverlayCard(
    BuildContext context,
    bool isAr,
    Restaurant vendor,
  ) {
    final areasCount = vendor.deliveryFeeAreas?.length ?? 0;
    final radiusStr = '${vendor.deliveryRadiusKm.toStringAsFixed(1)} km';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: AdminTheme.isDark ? 0.35 : 0.16,
            ),
            blurRadius: 18,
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
              color: AdminTheme.primaryOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AdminTheme.primaryOrange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vendor.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: AdminTheme.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isAr
                      ? 'النطاق الدائري: $radiusStr • المناطق المخصصة: $areasCount'
                      : 'Radius: $radiusStr • Custom Zones: $areasCount',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminTheme.textMedium,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _openVendorPolygonEditorDirect(vendor),
            icon: const Icon(Icons.draw_outlined, size: 16),
            label: Text(isAr ? 'رسم النطاق' : 'Draw Zone'),
            style: TextButton.styleFrom(
              foregroundColor: AdminTheme.primaryOrange,
            ),
          ),
          const SizedBox(width: 4),
          ElevatedButton.icon(
            onPressed: () => _openVendorDetailEditor(vendor),
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: Text(isAr ? 'الإعدادات' : 'Configure'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorsSidebarCard(
    BuildContext context,
    bool isAr,
    List<Map<String, dynamic>> appAreas,
  ) {
    final vendors = _filteredVendors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isAr
                    ? 'المتاجر ونطاقات التوصيل (${vendors.length})'
                    : 'Vendors & Delivery Zones (${vendors.length})',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.textDark,
                ),
              ),
              FilterChip(
                label: Text(
                  isAr ? 'المحددة بموقع فقط' : 'Mapped Only',
                  style: const TextStyle(fontSize: 11),
                ),
                selected: _onlyWithCoordinates,
                selectedColor: AdminTheme.primaryOrange.withValues(alpha: 0.18),
                checkmarkColor: AdminTheme.primaryOrange,
                onSelected: (v) => setState(() => _onlyWithCoordinates = v),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Vendor filter search bar
          TextField(
            controller: _vendorSearchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            style: TextStyle(
              fontSize: 13,
              color: AdminTheme.textDark,
            ),
            decoration: InputDecoration(
              hintText: isAr ? 'ابحث باسم المتجر...' : 'Filter vendors...',
              hintStyle: TextStyle(
                fontSize: 12.5,
                color: AdminTheme.textLight,
              ),
              prefixIcon: Icon(
                Icons.search,
                size: 18,
                color: AdminTheme.textLight,
              ),
              isDense: true,
              filled: true,
              fillColor: AdminTheme.backgroundWhite,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AdminTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AdminTheme.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AdminTheme.primaryOrange),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Vendors List
          Expanded(
            child: _isLoadingVendors
                ? const AppSpinnerLoader()
                : vendors.isEmpty
                ? Center(
                    child: Text(
                      isAr ? 'لا توجد متاجر مطابقة' : 'No matching vendors',
                      style: TextStyle(color: AdminTheme.textLight),
                    ),
                  )
                : ListView.separated(
                    itemCount: vendors.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final v = vendors[index];
                      final isSelected = v.id == _selectedVendorId;
                      final color = _colorForVendor(_allVendors.indexOf(v));
                      final customCount = v.deliveryFeeAreas?.length ?? 0;
                      final hasCoords = _hasValidCoords(v);

                      return InkWell(
                        onTap: () => _focusVendorOnMap(v),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? color.withValues(alpha: 0.08)
                                : AdminTheme.backgroundWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? color
                                  : AdminTheme.borderColor,
                              width: isSelected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            v.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                              color: AdminTheme.textDark,
                                            ),
                                          ),
                                        ),
                                        if (!hasCoords && customCount == 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.withValues(
                                                alpha: 0.15,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isAr ? 'بدون موقع' : 'No Coords',
                                              style: const TextStyle(
                                                fontSize: 9.5,
                                                color: Colors.deepOrange,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        _buildMiniBadge(
                                          icon: Icons.radar_rounded,
                                          text:
                                              '${v.deliveryRadiusKm.toStringAsFixed(0)} km',
                                          color: color,
                                        ),
                                        if (customCount > 0)
                                          _buildMiniBadge(
                                            icon: Icons.pentagon_outlined,
                                            text: isAr
                                                ? '$customCount مناطق مخصصة'
                                                : '$customCount custom zones',
                                            color: AdminTheme.primaryOrange,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: isAr
                                    ? 'رسم نطاق التوصيل على الخريطة'
                                    : 'Draw polygon zones on map',
                                icon: const Icon(
                                  Icons.draw_outlined,
                                  size: 18,
                                  color: AdminTheme.primaryOrange,
                                ),
                                onPressed: () =>
                                    _openVendorPolygonEditorDirect(v),
                              ),
                              IconButton(
                                tooltip: isAr
                                    ? 'تعديل إعدادات المتجر'
                                    : 'Edit vendor settings',
                                icon: Icon(
                                  Icons.edit_location_alt_outlined,
                                  size: 18,
                                  color: AdminTheme.textMedium,
                                ),
                                onPressed: () => _openVendorDetailEditor(v),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
