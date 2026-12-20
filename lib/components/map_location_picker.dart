import 'package:z_speed/l10n/app_localizations.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:z_speed/core/services/delivery_fee_calculator.dart';
import 'package:z_speed/core/services/routing_service.dart';
import 'package:z_speed/core/services/routing_config.dart';
import 'package:z_speed/features/restaurant/model/restaurant.dart';
import 'package:z_speed/features/restaurant/widgets/polygon_zone_map_editor.dart';

class MapLocationPicker extends StatefulWidget {
  final LatLng? initialLocation;
  final String? initialAddress;
  final bool showRadiusPicker;
  final double initialRadiusKm;
  final Restaurant? restaurant;
  final bool enforceDeliveryZone;
  final ValueChanged<Map<String, dynamic>>? onLocationConfirmed;
  final VoidCallback? onBackOrSkip;

  const MapLocationPicker({
    super.key,
    this.initialLocation,
    this.initialAddress,
    this.showRadiusPicker = false,
    this.initialRadiusKm = 10.0,
    this.restaurant,
    this.enforceDeliveryZone = false,
    this.onLocationConfirmed,
    this.onBackOrSkip,
  });

  @override
  State<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends State<MapLocationPicker> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  LatLng? _currentCenter;
  String _currentAddress = '';
  String _shortAddress = '';
  String _areaInfo = '';
  bool _isLoadingAddress = false;
  bool _isLoadingMap = true;
  bool _isLocating = false;

  // Search state
  List<Map<String, dynamic>> _searchResults = const [];
  bool _isSearching = false;
  bool _showSearchResults = false;
  Timer? _debounceTimer;

  // Global app delivery coverage zones configured in sys_settings/app_settings
  List<Map<String, dynamic>> _appDeliveryAreas = const [];
  // Configured vendors for unified/combined delivery coverage
  List<Restaurant> _configuredVendors = const [];

  late double _radiusKm;

  @override
  void initState() {
    super.initState();
    _radiusKm = widget.initialRadiusKm;
    if (widget.enforceDeliveryZone) {
      _loadCombinedDeliveryZones();
    }
    if (widget.initialLocation != null) {
      _currentCenter = widget.initialLocation;
      _currentAddress = widget.initialAddress ?? '';
      _isLoadingMap = false;
    } else {
      _determineInitialPosition();
    }
  }

  Future<void> _loadCombinedDeliveryZones() async {
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('sys_settings')
            .doc('app_settings')
            .get(),
        FirebaseFirestore.instance.collection('vendors').get(),
      ]);
      if (!mounted) return;

      final settingsDoc = results[0] as DocumentSnapshot<Map<String, dynamic>>;
      final vendorsSnap = results[1] as QuerySnapshot<Map<String, dynamic>>;

      final rawAreas = settingsDoc.data()?['appDeliveryAreas'];
      final appAreas = rawAreas is List
          ? rawAreas
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];

      final vendors = vendorsSnap.docs
          .map((doc) => Restaurant.fromMap(doc.data(), doc.id))
          .where(
            (v) =>
                v.isActive &&
                ((v.deliveryFeeAreas != null &&
                        v.deliveryFeeAreas!.isNotEmpty) ||
                    ((v.latitude != 0.0 || v.longitude != 0.0) &&
                        v.deliveryRadiusKm > 0)),
          )
          .toList();

      setState(() {
        _appDeliveryAreas = appAreas;
        _configuredVendors = vendors;
      });
    } catch (_) {
      // Ignore network errors; fallback leaves lists empty
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_currentAddress.isEmpty) {
      if (widget.initialLocation != null) {
        _currentAddress =
            widget.initialAddress ??
            AppLocalizations.of(context)!.selectedLocation;
      } else {
        _currentAddress = AppLocalizations.of(context)!.loadingLocation;
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  // ─── Location Detection ───────────────────────────────────────────

  Future<void> _determineInitialPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!mounted) return;
    if (!serviceEnabled) {
      _setDefaultLocation(
        AppLocalizations.of(context)!.locationServicesDisabled,
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (!mounted) return;
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        _setDefaultLocation(
          AppLocalizations.of(context)!.locationPermissionDenied,
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _setDefaultLocation(
        AppLocalizations.of(context)!.locationPermissionPermanentlyDenied,
      );
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      setState(() {
        _currentCenter = LatLng(position.latitude, position.longitude);
        _isLoadingMap = false;
      });
      _fetchAddressForCenter();
    } catch (e) {
      if (!mounted) return;
      _setDefaultLocation(
        AppLocalizations.of(context)!.failedToGetCurrentLocation,
      );
    }
  }

  void _setDefaultLocation(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      setState(() {
        _currentCenter = const LatLng(30.0444, 31.2357);
        _isLoadingMap = false;
      });
      _fetchAddressForCenter();
    }
  }

  Future<void> _goToMyLocation() async {
    setState(() => _isLocating = true);
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final newCenter = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentCenter = newCenter;
        _isLocating = false;
      });
      _mapController.move(newCenter, 18.0);
      _fetchAddressForCenter();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLocating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.couldNotDetectLocation),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  // ─── Search / Autocomplete ────────────────────────────────────────

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = const [];
        _showSearchResults = false;
      });
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _searchAddress(query.trim());
    });
  }

  Future<void> _searchAddress(String query) async {
    setState(() => _isSearching = true);

    try {
      final results = await RoutingService.instance.autocomplete(
        query,
        limit: 5,
        tag:
            'place:city,place:town,place:village,place:suburb,place:neighbourhood,highway:residential,highway:primary,highway:secondary',
      );
      if (mounted) {
        setState(() {
          _searchResults = results
              .map(
                (r) => {
                  'lat': r.lat,
                  'lon': r.lon,
                  'display_name': r.displayName,
                  'address': r.address != null
                      ? {
                          'road': r.address!.road,
                          'suburb': r.address!.suburb,
                          'neighbourhood': r.address!.neighbourhood,
                          'city': r.address!.city,
                          'state': r.address!.state,
                          'country': r.address!.country,
                        }
                      : null,
                },
              )
              .toList();
          _showSearchResults = _searchResults.isNotEmpty;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _showSearchResults = false;
        });
      }
    }
  }

  void _selectSearchResult(Map<String, dynamic> result) {
    final lat = double.tryParse(result['lat']?.toString() ?? '');
    final lon = double.tryParse(result['lon']?.toString() ?? '');

    if (lat != null && lon != null) {
      final newCenter = LatLng(lat, lon);
      setState(() {
        _currentCenter = newCenter;
        _showSearchResults = false;
        _searchResults = const [];
        _searchController.clear();
      });
      _mapController.move(newCenter, 17.0);
      _fetchAddressForCenter();
    }

    FocusScope.of(context).unfocus();
  }

  // ─── Reverse Geocoding ────────────────────────────────────────────

  String _buildDetailedAddress(Map<String, dynamic> data) {
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) {
      return data['display_name'] as String? ?? 'Unknown location';
    }

    final parts = <String>[];

    final houseNumber = address['house_number'] as String?;
    final road = address['road'] as String?;
    if (road != null && road.isNotEmpty) {
      if (houseNumber != null && houseNumber.isNotEmpty) {
        parts.add('$houseNumber $road');
      } else {
        parts.add(road);
      }
    }

    final neighbourhood = address['neighbourhood'] as String?;
    final suburb = address['suburb'] as String?;
    final quarter = address['quarter'] as String?;
    final hamlet = address['hamlet'] as String?;
    final village = address['village'] as String?;

    final area = neighbourhood ?? suburb ?? quarter ?? hamlet ?? village;
    if (area != null && area.isNotEmpty && !parts.contains(area)) {
      parts.add(area);
    }

    final city = address['city'] as String?;
    final town = address['town'] as String?;
    final county = address['county'] as String?;
    final cityName = city ?? town ?? county;
    if (cityName != null && cityName.isNotEmpty && !parts.contains(cityName)) {
      parts.add(cityName);
    }

    final state = address['state'] as String?;
    if (state != null && state.isNotEmpty && !parts.contains(state)) {
      parts.add(state);
    }

    final country = address['country'] as String?;
    if (country != null && country.isNotEmpty) {
      parts.add(country);
    }

    if (parts.isEmpty) {
      return data['display_name'] as String? ?? 'Unknown location';
    }

    return parts.join(', ');
  }

  String _buildShortAddress(Map<String, dynamic> data) {
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) return '';

    final parts = <String>[];

    final road = address['road'] as String?;
    final houseNumber = address['house_number'] as String?;
    if (road != null && road.isNotEmpty) {
      if (houseNumber != null && houseNumber.isNotEmpty) {
        parts.add('$houseNumber $road');
      } else {
        parts.add(road);
      }
    }

    final neighbourhood = address['neighbourhood'] as String?;
    final suburb = address['suburb'] as String?;
    final quarter = address['quarter'] as String?;
    final area = neighbourhood ?? suburb ?? quarter;
    if (area != null && area.isNotEmpty && !parts.contains(area)) {
      parts.add(area);
    }

    return parts.join(' - ');
  }

  String _buildAreaInfo(Map<String, dynamic> data) {
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) return '';

    final parts = <String>[];

    final city = address['city'] as String?;
    final town = address['town'] as String?;
    final county = address['county'] as String?;
    final village = address['village'] as String?;
    final cityName = city ?? town ?? county ?? village;
    if (cityName != null && cityName.isNotEmpty) {
      parts.add(cityName);
    }

    final state = address['state'] as String?;
    if (state != null && state.isNotEmpty && state != cityName) {
      parts.add(state);
    }

    final country = address['country'] as String?;
    if (country != null && country.isNotEmpty) {
      parts.add(country);
    }

    return parts.join(', ');
  }

  Future<void> _fetchAddressForCenter() async {
    if (_currentCenter == null) return;

    setState(() => _isLoadingAddress = true);

    try {
      final result = await RoutingService.instance.reverseGeocodeDetailed(
        _currentCenter!.latitude,
        _currentCenter!.longitude,
        zoom: 18,
      );
      if (result != null && mounted) {
        final addressMap = result.address.toJson();
        final data = <String, dynamic>{
          'display_name': result.displayName,
          'address': addressMap,
        };
        setState(() {
          _currentAddress = _buildDetailedAddress(data);
          _shortAddress = _buildShortAddress(data);
          _areaInfo = _buildAreaInfo(data);
          _isLoadingAddress = false;
        });
      } else if (mounted) {
        setState(() {
          _currentAddress = 'Location info unavailable';
          _shortAddress = 'Location info unavailable';
          _areaInfo = '';
          _isLoadingAddress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _currentAddress = 'Error fetching address';
          _shortAddress = 'Error fetching address';
          _areaInfo = '';
          _isLoadingAddress = false;
        });
      }
    }
  }

  // ─── Build UI ─────────────────────────────────────────────────────

  bool get _isDeliveryZoneMode => widget.enforceDeliveryZone;

  String? _matchedZoneName(bool isAr) {
    if (_currentCenter == null) return null;
    final r = widget.restaurant;
    if (r != null &&
        r.deliveryFeeAreas != null &&
        r.deliveryFeeAreas!.isNotEmpty) {
      for (final area in r.deliveryFeeAreas!) {
        if (DeliveryFeeCalculator.isCustomerInArea(
          _currentCenter!.latitude,
          _currentCenter!.longitude,
          area,
        )) {
          final arName = (area['nameAr'] as String?)?.trim() ?? '';
          final enName = (area['name'] as String?)?.trim() ?? '';
          return (isAr && arName.isNotEmpty)
              ? arName
              : (enName.isNotEmpty ? enName : null);
        }
      }
      return null;
    }

    for (final area in _appDeliveryAreas) {
      if (DeliveryFeeCalculator.isCustomerInArea(
        _currentCenter!.latitude,
        _currentCenter!.longitude,
        area,
      )) {
        final arName = (area['nameAr'] as String?)?.trim() ?? '';
        final enName = (area['name'] as String?)?.trim() ?? '';
        return (isAr && arName.isNotEmpty)
            ? arName
            : (enName.isNotEmpty ? enName : null);
      }
    }

    for (final v in _configuredVendors) {
      if (v.deliveryFeeAreas != null && v.deliveryFeeAreas!.isNotEmpty) {
        for (final area in v.deliveryFeeAreas!) {
          if (DeliveryFeeCalculator.isCustomerInArea(
            _currentCenter!.latitude,
            _currentCenter!.longitude,
            area,
          )) {
            final arName = (area['nameAr'] as String?)?.trim() ?? '';
            final enName = (area['name'] as String?)?.trim() ?? '';
            if (isAr && arName.isNotEmpty) return arName;
            if (enName.isNotEmpty) return enName;
          }
        }
      }
    }
    return null;
  }

  bool get _isWithinVendorZone {
    if (!_isDeliveryZoneMode) return true;
    if (_currentCenter == null) return false;

    final r = widget.restaurant;
    if (r != null) {
      return DeliveryFeeCalculator.isWithinDeliveryRadius(
        restaurant: r,
        customerLat: _currentCenter!.latitude,
        customerLng: _currentCenter!.longitude,
      );
    }

    // Combined coverage: Global app delivery areas + all active vendor delivery zones
    if (_appDeliveryAreas.isEmpty && _configuredVendors.isEmpty) return true;

    for (final area in _appDeliveryAreas) {
      if (DeliveryFeeCalculator.isCustomerInArea(
        _currentCenter!.latitude,
        _currentCenter!.longitude,
        area,
      )) {
        return true;
      }
    }

    for (final vendor in _configuredVendors) {
      if (DeliveryFeeCalculator.isWithinDeliveryRadius(
        restaurant: vendor,
        customerLat: _currentCenter!.latitude,
        customerLng: _currentCenter!.longitude,
      )) {
        return true;
      }
    }

    return false;
  }

  List<Widget> _buildVendorDeliveryZoneLayers() {
    if (!_isDeliveryZoneMode) return const [];
    final polygons = <Polygon>[];
    final rawCircles = <({LatLng center, double radiusMeters})>[];

    const zoneFillColor = Color(0xFFF35535);
    const zoneBorderColor = Color(0xFFD83B1A);

    void addAreaShape(Map<String, dynamic> area) {
      final pts = parsePolygonPoints(area['polygon']);
      if (pts.length >= 3) {
        polygons.add(
          Polygon(
            points: pts,
            color: zoneFillColor.withValues(alpha: 0.22),
            borderColor: zoneBorderColor,
            borderStrokeWidth: 2.2,
          ),
        );
      } else {
        final cLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
        final cLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
        final rKm = (area['radiusKm'] as num?)?.toDouble() ?? 5.0;
        if (cLat != 0.0 || cLng != 0.0) {
          rawCircles.add((
            center: LatLng(cLat, cLng),
            radiusMeters: rKm * 1000,
          ));
        }
      }
    }

    final r = widget.restaurant;
    if (r != null) {
      if (r.deliveryFeeAreas != null && r.deliveryFeeAreas!.isNotEmpty) {
        for (final area in r.deliveryFeeAreas!) {
          addAreaShape(area);
        }
      } else if ((r.latitude != 0.0 || r.longitude != 0.0) &&
          r.deliveryRadiusKm > 0) {
        rawCircles.add((
          center: LatLng(r.latitude, r.longitude),
          radiusMeters: r.deliveryRadiusKm * 1000,
        ));
      }
    } else {
      for (final area in _appDeliveryAreas) {
        addAreaShape(area);
      }
      for (final v in _configuredVendors) {
        if (v.deliveryFeeAreas != null && v.deliveryFeeAreas!.isNotEmpty) {
          for (final area in v.deliveryFeeAreas!) {
            addAreaShape(area);
          }
        } else if ((v.latitude != 0.0 || v.longitude != 0.0) &&
            v.deliveryRadiusKm > 0) {
          rawCircles.add((
            center: LatLng(v.latitude, v.longitude),
            radiusMeters: v.deliveryRadiusKm * 1000,
          ));
        }
      }
    }

    // Merge overlapping/contained circles into unified non-nested circles
    final mergedCircles = _mergeOverlappingCircles(rawCircles);
    final circleMarkers = mergedCircles
        .map(
          (c) => CircleMarker(
            point: c.center,
            radius: c.radiusMeters,
            useRadiusInMeter: true,
            color: zoneFillColor.withValues(alpha: 0.20),
            borderColor: zoneBorderColor,
            borderStrokeWidth: 2.2,
          ),
        )
        .toList();

    return [
      if (circleMarkers.isNotEmpty) CircleLayer(circles: circleMarkers),
      if (polygons.isNotEmpty) PolygonLayer(polygons: polygons),
    ];
  }

  /// Combines overlapping or nested circles into clean unified bounding circles
  /// so no inner rings or stacked darker circles appear inside an outer circle.
  List<({LatLng center, double radiusMeters})> _mergeOverlappingCircles(
    List<({LatLng center, double radiusMeters})> input,
  ) {
    if (input.length <= 1) return input;
    const distance = Distance();
    final list = List<({LatLng center, double radiusMeters})>.of(input)
      ..sort((a, b) => b.radiusMeters.compareTo(a.radiusMeters));

    bool changed = true;
    while (changed) {
      changed = false;
      for (int i = 0; i < list.length; i++) {
        for (int j = i + 1; j < list.length; j++) {
          final a = list[i];
          final b = list[j];
          final d = distance.as(LengthUnit.Meter, a.center, b.center);

          // If circle A completely contains circle B
          if (d + b.radiusMeters <= a.radiusMeters) {
            list.removeAt(j);
            changed = true;
            break;
          }
          // If circle B completely contains circle A
          if (d + a.radiusMeters <= b.radiusMeters) {
            list[i] = b;
            list.removeAt(j);
            changed = true;
            break;
          }
          // If circles A and B overlap, merge them into their minimal enclosing circle
          if (d <= a.radiusMeters + b.radiusMeters) {
            final newRadius = (d + a.radiusMeters + b.radiusMeters) / 2.0;
            final ratio = d > 0 ? (newRadius - a.radiusMeters) / d : 0.0;
            final newLat =
                a.center.latitude +
                ratio * (b.center.latitude - a.center.latitude);
            final newLng =
                a.center.longitude +
                ratio * (b.center.longitude - a.center.longitude);
            list[i] = (center: LatLng(newLat, newLng), radiusMeters: newRadius);
            list.removeAt(j);
            changed = true;
            break;
          }
        }
        if (changed) break;
      }
    }
    return list;
  }

  Widget _buildBrandCenterPin() {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final insideZone = _isWithinVendorZone;
    final zoneName = _matchedZoneName(isAr);
    final pinColor = insideZone
        ? const Color(0xFFF35535)
        : const Color(0xFF64748B);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Floating pill badge above pin
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: insideZone
                ? const Color(0xFF0F172A)
                : const Color(0xFF475569),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: insideZone
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF87171),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                insideZone
                    ? (zoneName ??
                          (isAr ? 'متاح التوصيل هنا' : 'Delivery available'))
                    : (isAr ? 'خارج نطاق التوصيل' : 'Outside delivery zone'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        // Pin + inner circle + ground shadow dot
        SizedBox(
          width: 60,
          height: 64,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Ground target shadow dot
              Positioned(
                bottom: 2,
                child: Container(
                  width: 14,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              // Main teardrop marker
              Positioned(
                top: 0,
                child: Icon(
                  Icons.location_on_rounded,
                  size: 58,
                  color: pinColor,
                  shadows: [
                    BoxShadow(
                      color: pinColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
              ),
              // Inner crisp white badge with brand icon
              Positioned(
                top: 10,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    insideZone
                        ? Icons.delivery_dining_rounded
                        : Icons.location_off_rounded,
                    size: 16,
                    color: pinColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryZoneBottomBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final insideZone = _isWithinVendorZone;
    final zoneName = _matchedZoneName(isAr);
    final canConfirm =
        insideZone && !_isLoadingAddress && _currentCenter != null;

    return PositionedDirectional(
      bottom: 0,
      start: 0,
      end: 0,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181B26) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: isDark
              ? Border.all(color: const Color(0xFF2A2F40), width: 1)
              : null,
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF0F172A,
              ).withValues(alpha: isDark ? 0.3 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2A2F40)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Coverage status banner pill
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: insideZone
                      ? const Color(
                          0xFFF35535,
                        ).withValues(alpha: isDark ? 0.15 : 0.08)
                      : (isDark
                            ? const Color(0xFF3B1818)
                            : const Color(0xFFFEF2F2)),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: insideZone
                        ? const Color(0xFFF35535).withValues(alpha: isDark ? 0.35 : 0.25)
                        : (isDark
                              ? const Color(0xFFEF4444).withValues(alpha: 0.35)
                              : const Color(0xFFFECACA)),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      insideZone
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      size: 18,
                      color: insideZone
                          ? const Color(0xFFF35535)
                          : (isDark
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFDC2626)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        insideZone
                            ? (zoneName != null
                                  ? (isAr
                                        ? 'منطقة التوصيل: $zoneName'
                                        : 'Delivery Zone: $zoneName')
                                  : (isAr
                                        ? 'هذا الموقع داخل نطاق التوصيل المتاح'
                                        : 'Location is within our delivery zone'))
                            : (isAr
                                  ? 'عذراً، هذا الموقع خارج مناطق التوصيل المظللة'
                                  : 'Sorry, this pin is outside the shaded delivery zones'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: insideZone
                              ? (isDark
                                  ? const Color(0xFFFF8A65)
                                  : const Color(0xFFD83B1A))
                              : (isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Detected Address Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF35535).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Color(0xFFF35535),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _isLoadingAddress
                        ? _buildLoadingSkeleton()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _shortAddress.isNotEmpty
                                    ? _shortAddress
                                    : _currentAddress,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_areaInfo.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  _areaInfo,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Action Row: GPS Button + Confirm / Out-of-Zone Button
              Row(
                children: [
                  // Brand My Location Button
                  Material(
                    color: isDark
                        ? const Color(0xFF222636)
                        : const Color(0xFFFFF3F0),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: _isLocating ? null : _goToMyLocation,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(
                              0xFFF35535,
                            ).withValues(alpha: 0.35),
                            width: 1.4,
                          ),
                        ),
                        child: Center(
                          child: _isLocating
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFFF35535),
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  color: Color(0xFFF35535),
                                  size: 24,
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Main Confirm / Outside Delivery Zone Button
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: canConfirm
                            ? () {
                                final payload = {
                                  'lat': _currentCenter!.latitude,
                                  'lng': _currentCenter!.longitude,
                                  'radiusKm': _radiusKm,
                                  'address': _currentAddress,
                                };
                                if (widget.onLocationConfirmed != null) {
                                  widget.onLocationConfirmed!(payload);
                                } else {
                                  Navigator.pop(context, payload);
                                }
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF35535),
                          disabledBackgroundColor: isDark
                              ? const Color(0xFF222636)
                              : const Color(0xFFE2E8F0),
                          disabledForegroundColor: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF64748B),
                          foregroundColor: Colors.white,
                          elevation: insideZone ? 3 : 0,
                          shadowColor: const Color(
                            0xFFF35535,
                          ).withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: isDark && !canConfirm
                                ? const BorderSide(color: Color(0xFF2A2F40))
                                : BorderSide.none,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              insideZone
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.location_off_outlined,
                              size: 20,
                              color: insideZone
                                  ? Colors.white
                                  : (isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B)),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                insideZone
                                    ? (_isLoadingAddress
                                          ? (isAr
                                                ? 'جاري تحديد العنوان...'
                                                : 'Loading address...')
                                          : (isAr
                                                ? 'تأكيد الموقع'
                                                : AppLocalizations.of(
                                                    context,
                                                  )!.confirmLocation))
                                    : (isAr
                                          ? 'خارج منطقة التوصيل'
                                          : 'Outside Delivery Zone'),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: insideZone
                                      ? Colors.white
                                      : (isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1117) : Colors.grey[100],
      body: _isLoadingMap
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFF35535)),
            )
          : Stack(
              children: [
                // ── Map ──
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentCenter!,
                    initialZoom: _isDeliveryZoneMode ? 11.2 : 17.0,
                    onPositionChanged: (position, hasGesture) {
                      if (hasGesture) {
                        if (_isDeliveryZoneMode) {
                          setState(() {
                            _currentCenter = position.center;
                          });
                        } else {
                          _currentCenter = position.center;
                        }
                      }
                    },
                    onMapEvent: (event) {
                      if (event is MapEventMoveEnd) {
                        _fetchAddressForCenter();
                      }
                    },
                    onTap: (_, _) {
                      // Dismiss search when tapping map
                      setState(() => _showSearchResults = false);
                      FocusScope.of(context).unfocus();
                    },
                  ),
                  children: [
                    RoutingConfig.tileLayer(context),
                    if (widget.restaurant != null || _isDeliveryZoneMode)
                      ..._buildVendorDeliveryZoneLayers(),
                    if (widget.showRadiusPicker && _currentCenter != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: _currentCenter!,
                            radius: _radiusKm * 1000,
                            useRadiusInMeter: true,
                            color: const Color(
                              0xFFF35535,
                            ).withValues(alpha: 0.22),
                            borderColor: const Color(0xFFF35535),
                            borderStrokeWidth: 3.0,
                          ),
                        ],
                      ),
                  ],
                ),

                // ── Center pin ──
                Center(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      bottom: _isDeliveryZoneMode ? 76.0 : 44.0,
                    ),
                    child: _isDeliveryZoneMode
                        ? _buildBrandCenterPin()
                        : Icon(
                            Icons.location_on,
                            size: 50,
                            color: const Color(0xFFF35535),
                            shadows: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                  ),
                ),

                // ── Search Bar + Results (top) ──
                _buildSearchOverlay(),

                // ── Zoom controls + My Location (stacked on right) ──
                if (!_showSearchResults)
                  PositionedDirectional(
                    bottom: widget.showRadiusPicker
                        ? 370
                        : (_isDeliveryZoneMode ? 260 : 290),
                    end: 16,
                    child: Column(
                      children: [
                        if (!_isDeliveryZoneMode) ...[
                          // My Location button above zoom
                          Material(
                            elevation: 4,
                            shape: CircleBorder(
                              side: isDark
                                  ? const BorderSide(
                                      color: Color(0xFF2A2F40),
                                      width: 1,
                                    )
                                  : BorderSide.none,
                            ),
                            color: isDark
                                ? const Color(0xFF181B26)
                                : Colors.white,
                            child: InkWell(
                              onTap: _isLocating ? null : _goToMyLocation,
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                ),
                                child: _isLocating
                                    ? const Padding(
                                        padding: EdgeInsets.all(11),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Color(0xFFF35535),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.my_location_rounded,
                                        color: Color(0xFFF35535),
                                        size: 22,
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _buildZoomButton(Icons.add, () {
                          final zoom = _mapController.camera.zoom;
                          _mapController.move(_currentCenter!, zoom + 1);
                        }),
                        const SizedBox(height: 8),
                        _buildZoomButton(Icons.remove, () {
                          final zoom = _mapController.camera.zoom;
                          _mapController.move(_currentCenter!, zoom - 1);
                        }),
                      ],
                    ),
                  ),

                // ── Bottom address panel / Delivery Zone Bar ──
                if (!_showSearchResults)
                  _isDeliveryZoneMode
                      ? _buildDeliveryZoneBottomBar()
                      : _buildBottomPanel(),
              ],
            ),
    );
  }

  // ─── Search Overlay ───────────────────────────────────────────────

  Widget _buildSearchOverlay() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final canPop = Navigator.canPop(context);
    return PositionedDirectional(
      top: 0,
      start: 0,
      end: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
          child: Column(
            children: [
              // Search bar row
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF181B26) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: isDark
                      ? Border.all(color: const Color(0xFF2A2F40), width: 1)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFF0F172A,
                      ).withValues(alpha: isDark ? 0.3 : 0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Back button or brand icon on root screen
                    if (canPop || widget.onBackOrSkip != null)
                      IconButton(
                        onPressed: () {
                          if (canPop) {
                            Navigator.pop(context);
                          } else if (widget.onBackOrSkip != null) {
                            widget.onBackOrSkip!();
                          }
                        },
                        icon: Icon(
                          Icons.adaptive.arrow_back,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(14, 0, 8, 0),
                        child: Icon(
                          Icons.my_location_rounded,
                          color: Color(0xFFF35535),
                          size: 22,
                        ),
                      ),
                    // Search field
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        onTap: () {
                          if (_searchResults.isNotEmpty) {
                            setState(() => _showSearchResults = true);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: isAr
                              ? 'ابحث عن عنوان أو منطقة...'
                              : 'Search for an address or area...',
                          hintStyle: TextStyle(
                            color: isDark
                                ? const Color(0xFF64748B)
                                : Colors.grey.shade400,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF333333),
                        ),
                      ),
                    ),
                    // Loading or clear
                    if (_isSearching)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFF35535),
                          ),
                        ),
                      )
                    else if (_searchController.text.isNotEmpty)
                      IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchResults = const [];
                            _showSearchResults = false;
                          });
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : Colors.grey.shade400,
                          size: 20,
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          Icons.search_rounded,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : Colors.grey.shade400,
                          size: 22,
                        ),
                      ),
                  ],
                ),
              ),

              // Search results dropdown
              if (_showSearchResults && _searchResults.isNotEmpty)
                Container(
                  margin: const EdgeInsetsDirectional.only(top: 4),
                  constraints: const BoxConstraints(maxHeight: 280),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF181B26) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: isDark
                        ? Border.all(color: const Color(0xFF2A2F40), width: 1)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.3 : 0.1,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: isDark
                            ? const Color(0xFF2A2F40)
                            : Colors.grey.shade100,
                      ),
                      itemBuilder: (context, index) {
                        final result = _searchResults[index];
                        return _buildSearchResultItem(result);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResultItem(Map<String, dynamic> result) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayName = result['display_name'] as String? ?? '';
    final address = result['address'] as Map<String, dynamic>?;

    // Build a primary label (road + area) and a secondary label (city, country)
    String primary = '';
    String secondary = '';

    if (address != null) {
      final road =
          address['road'] as String? ?? address['name'] as String? ?? '';
      final suburb = address['suburb'] as String?;
      final neighbourhood = address['neighbourhood'] as String?;
      final area = neighbourhood ?? suburb;

      if (road.isNotEmpty) {
        primary = area != null ? '$road, $area' : road;
      } else if (area != null) {
        primary = area;
      }

      final city =
          address['city'] as String? ?? address['town'] as String? ?? '';
      final state = address['state'] as String? ?? '';
      final country = address['country'] as String? ?? '';
      final secondaryParts = [
        city,
        state,
        country,
      ].where((s) => s.isNotEmpty).toList();
      secondary = secondaryParts.join(', ');
    }

    // Fall back to display_name if parsing failed
    if (primary.isEmpty) {
      final parts = displayName.split(',');
      primary = parts.isNotEmpty ? parts[0].trim() : displayName;
      secondary = parts.length > 1
          ? parts.sublist(1).map((s) => s.trim()).join(', ')
          : '';
    }

    return InkWell(
      onTap: () => _selectSearchResult(result),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF35535).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                color: Color(0xFFF35535),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primary,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF333333),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (secondary.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      secondary,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.north_west_rounded,
              size: 16,
              color: isDark ? const Color(0xFF64748B) : Colors.grey.shade300,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Bottom Panel ─────────────────────────────────────────────────

  Widget _buildBottomPanel() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return PositionedDirectional(
      bottom: 0,
      start: 0,
      end: 0,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181B26) : Colors.white,
          border: isDark
              ? Border.all(color: const Color(0xFF2A2F40), width: 1)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2A2F40)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Address display
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF35535).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Color(0xFFF35535),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _isLoadingAddress
                        ? _buildLoadingSkeleton()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _shortAddress.isNotEmpty
                                    ? _shortAddress
                                    : _currentAddress,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF333333),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_areaInfo.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _areaInfo,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),

              // Coordinates chip
              if (_currentCenter != null && !_isLoadingAddress)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 10, start: 58),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF222636)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: isDark
                          ? Border.all(
                              color: const Color(0xFF2A2F40),
                              width: 0.8,
                            )
                          : null,
                    ),
                    child: Text(
                      '${_currentCenter!.latitude.toStringAsFixed(6)}, ${_currentCenter!.longitude.toStringAsFixed(6)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade500,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

              if (widget.showRadiusPicker) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'نطاق التغطية المستهدف' : 'Target Coverage Radius',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF35535).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isAr
                            ? '${_radiusKm.toStringAsFixed(0)} كم'
                            : '${_radiusKm.toStringAsFixed(0)} km',
                        style: const TextStyle(
                          color: Color(0xFFF35535),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _radiusKm,
                  min: 1.0,
                  max: 100.0,
                  divisions: 99,
                  activeColor: const Color(0xFFF35535),
                  label: isAr
                      ? '${_radiusKm.toStringAsFixed(0)} كم'
                      : '${_radiusKm.toStringAsFixed(0)} km',
                  onChanged: (val) {
                    setState(() {
                      _radiusKm = val;
                    });
                  },
                ),
              ],

              const SizedBox(height: 20),

              // Confirm button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoadingAddress
                      ? null
                      : () {
                          Navigator.pop(context, {
                            'lat': _currentCenter!.latitude,
                            'lng': _currentCenter!.longitude,
                            'radiusKm': _radiusKm,
                            'address': _currentAddress,
                          });
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF35535),
                    disabledBackgroundColor: isDark
                        ? const Color(0xFF222636)
                        : Colors.grey.shade300,
                    disabledForegroundColor: isDark
                        ? const Color(0xFF64748B)
                        : Colors.grey.shade500,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.confirmLocation,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Utility Widgets ──────────────────────────────────────────────

  Widget _buildLoadingSkeleton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 16,
          width: 180,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF222636) : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 12,
          width: 120,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }

  Widget _buildZoomButton(IconData icon, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: isDark
            ? const BorderSide(color: Color(0xFF2A2F40), width: 1)
            : BorderSide.none,
      ),
      color: isDark ? const Color(0xFF181B26) : Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: isDark ? Colors.white : const Color(0xFF333333),
            size: 22,
          ),
        ),
      ),
    );
  }
}
