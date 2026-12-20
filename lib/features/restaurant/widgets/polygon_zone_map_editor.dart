import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:z_speed/core/services/delivery_fee_calculator.dart';
import 'package:z_speed/core/services/routing_config.dart';

/// Helper to parse a `polygon` list from Firestore (`List<dynamic>`) into `List<LatLng>`.
List<LatLng> parsePolygonPoints(dynamic rawPolygon) {
  if (rawPolygon is! List) return const [];
  final points = <LatLng>[];
  for (final item in rawPolygon) {
    if (item is Map) {
      final lat = (item['lat'] as num?)?.toDouble();
      final lng = (item['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        points.add(LatLng(lat, lng));
      }
    }
  }
  return points;
}

class PolygonZoneMapEditor extends StatefulWidget {
  final List<Map<String, dynamic>> initialAreas;
  final LatLng? initialCenter;

  const PolygonZoneMapEditor({
    super.key,
    required this.initialAreas,
    this.initialCenter,
  });

  @override
  State<PolygonZoneMapEditor> createState() => _PolygonZoneMapEditorState();
}

class _PolygonZoneMapEditorState extends State<PolygonZoneMapEditor> {
  final MapController _mapController = MapController();
  late List<Map<String, dynamic>> _areas;
  final List<LatLng> _drawnPoints = [];

  @override
  void initState() {
    super.initState();
    _areas = widget.initialAreas
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    // If user is not currently mid-drawing, check if they tapped an existing polygon zone to edit/delete it
    if (_drawnPoints.isEmpty) {
      for (int i = _areas.length - 1; i >= 0; i--) {
        final area = _areas[i];
        if (DeliveryFeeCalculator.isCustomerInArea(
          point.latitude,
          point.longitude,
          area,
        )) {
          _showEditExistingZoneSheet(i);
          return;
        }
      }
    }

    setState(() {
      _drawnPoints.add(point);
    });
  }

  Future<void> _showEditExistingZoneSheet(int index) async {
    final isAr = _isAr;
    final area = _areas[index];
    final nameCtrl = TextEditingController(
      text: (isAr
              ? (area['nameAr'] as String? ?? area['name'] as String?)
              : area['name'] as String?) ??
          '',
    );
    final currentFee = (area['totalFee'] as num?)?.toDouble() ??
        (area['fixedFee'] as num?)?.toDouble() ??
        50.0;
    final feeCtrl = TextEditingController(text: currentFee.toStringAsFixed(0));

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isAr ? 'تعديل منطقة التوصيل' : 'Edit Delivery Zone',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: isAr ? 'اسم المنطقة' : 'Zone Name',
                prefixIcon: const Icon(Icons.label_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText:
                    isAr ? 'رسوم التوصيل (ج.م)' : 'Delivery Fee (EGP)',
                prefixIcon: const Icon(Icons.payments_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
            label: Text(
              isAr ? 'حذف المنطقة' : 'Delete',
              style: const TextStyle(color: Colors.red),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35535),
              foregroundColor: Colors.white,
            ),
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );

    if (!mounted || action == null || action == 'cancel') return;

    if (action == 'delete') {
      setState(() {
        _areas.removeAt(index);
      });
    } else if (action == 'save') {
      final fee =
          (double.tryParse(feeCtrl.text.trim()) ?? currentFee).clamp(0.0, 5000.0);
      final updatedName = nameCtrl.text.trim();
      setState(() {
        _areas[index] = {
          ...area,
          if (updatedName.isNotEmpty) 'name': updatedName,
          if (updatedName.isNotEmpty) 'nameAr': updatedName,
          'totalFee': fee,
          'fixedFee': fee,
        };
      });
    }
  }

  Future<void> _saveCustomDrawnPolygon() async {
    if (_drawnPoints.length < 3) return;
    final isAr = _isAr;
    final nameCtrl = TextEditingController(
      text: isAr
          ? 'منطقة توصيل ${_areas.length + 1}'
          : 'Delivery Zone ${_areas.length + 1}',
    );
    final feeCtrl = TextEditingController(text: '50');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isAr ? 'حفظ منطقة التوصيل' : 'Save Delivery Zone',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: isAr ? 'اسم المنطقة' : 'Zone Name',
                prefixIcon: const Icon(Icons.label_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText:
                    isAr ? 'رسوم التوصيل (ج.م)' : 'Delivery Fee (EGP)',
                prefixIcon: const Icon(Icons.payments_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35535),
              foregroundColor: Colors.white,
            ),
            child: Text(isAr ? 'إضافة المنطقة' : 'Add Zone'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final fee =
          (double.tryParse(feeCtrl.text.trim()) ?? 50.0).clamp(0.0, 5000.0);
      final name = nameCtrl.text.trim().isNotEmpty
          ? nameCtrl.text.trim()
          : (isAr ? 'منطقة مخصصة' : 'Custom Zone');

      double latSum = 0;
      double lngSum = 0;
      for (final pt in _drawnPoints) {
        latSum += pt.latitude;
        lngSum += pt.longitude;
      }
      final centerLat = latSum / _drawnPoints.length;
      final centerLng = lngSum / _drawnPoints.length;

      setState(() {
        _areas.add({
          'id': 'custom_${DateTime.now().millisecondsSinceEpoch}',
          'name': name,
          'nameAr': name,
          'type': 'polygon',
          'polygon': _drawnPoints
              .map((pt) => {'lat': pt.latitude, 'lng': pt.longitude})
              .toList(),
          'centerLat': centerLat,
          'centerLng': centerLng,
          'radiusKm': 5.0,
          'totalFee': fee,
          'fixedFee': fee,
        });
        _drawnPoints.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr;
    final initialMapCenter =
        widget.initialCenter != null &&
                (widget.initialCenter!.latitude != 0.0 ||
                    widget.initialCenter!.longitude != 0.0)
            ? widget.initialCenter!
            : const LatLng(30.0444, 31.2357);

    final savedCustomPolygons = <Polygon>[];
    final savedCircles = <CircleMarker>[];
    for (final area in _areas) {
      final pts = parsePolygonPoints(area['polygon']);
      if (pts.length >= 3) {
        savedCustomPolygons.add(
          Polygon(
            points: pts,
            color: const Color(0xFFF35535).withValues(alpha: 0.28),
            borderColor: const Color(0xFFD83B1A),
            borderStrokeWidth: 2.4,
            label: (isAr ? (area['nameAr'] ?? area['name']) : area['name'])
                ?.toString(),
            labelStyle: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      } else {
        final cLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
        final cLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
        final rKm = (area['radiusKm'] as num?)?.toDouble() ?? 5.0;
        if (cLat != 0.0 || cLng != 0.0) {
          savedCircles.add(
            CircleMarker(
              point: LatLng(cLat, cLng),
              radius: rKm * 1000,
              useRadiusInMeter: true,
              color: const Color(0xFFF35535).withValues(alpha: 0.24),
              borderColor: const Color(0xFFD83B1A),
              borderStrokeWidth: 2.2,
            ),
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0.5,
        title: Text(
          isAr ? 'رسم مناطق التوصيل' : 'Draw Delivery Zones',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, _areas),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(
                isAr
                    ? 'حفظ (${_areas.length})'
                    : 'Save (${_areas.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF35535),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialMapCenter,
              initialZoom: 12.0,
              onTap: _onMapTap,
            ),
            children: [
              RoutingConfig.tileLayer(context),
              if (savedCircles.isNotEmpty) CircleLayer(circles: savedCircles),
              if (savedCustomPolygons.isNotEmpty)
                PolygonLayer(polygons: savedCustomPolygons),
              if (_drawnPoints.length >= 2)
                PolygonLayer(
                  polygons: [
                    Polygon(
                      points: _drawnPoints,
                      color: const Color(0xFFF35535).withValues(alpha: 0.35),
                      borderColor: const Color(0xFFD83B1A),
                      borderStrokeWidth: 2.5,
                    ),
                  ],
                ),
              if (_drawnPoints.isNotEmpty)
                MarkerLayer(
                  markers: _drawnPoints.asMap().entries.map((entry) {
                    return Marker(
                      point: entry.value,
                      width: 26,
                      height: 26,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF35535),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),

          // Top instruction banner
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                isAr
                    ? 'اضغط على الخريطة لوضع نقاط حدود منطقة التوصيل (3 نقاط على الأقل)، أو اضغط على منطقة مرسومة لتعديلها'
                    : 'Tap points on the map to draw a delivery zone boundary (min 3 points), or tap an existing zone to edit it',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),

          // Bottom Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildDrawCustomBottomPanel(isAr),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawCustomBottomPanel(bool isAr) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: _drawnPoints.isEmpty
                  ? null
                  : () => setState(() => _drawnPoints.removeLast()),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: Text(isAr ? 'تراجع' : 'Undo'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _drawnPoints.isEmpty
                  ? null
                  : () => setState(() => _drawnPoints.clear()),
              icon: const Icon(Icons.clear_rounded, size: 18),
              label: Text(isAr ? 'مسح' : 'Clear'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _drawnPoints.length < 3
                    ? null
                    : _saveCustomDrawnPolygon,
                icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                label: Text(
                  isAr
                      ? 'إضافة المنطقة (${_drawnPoints.length} نقاط)'
                      : 'Add Zone (${_drawnPoints.length} pts)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF35535),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
