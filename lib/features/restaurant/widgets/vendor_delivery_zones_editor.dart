import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:z_speed/core/services/routing_config.dart';
import 'package:z_speed/features/restaurant/widgets/polygon_zone_map_editor.dart';
import 'package:z_speed/features/restaurant_owner/widgets/delivery_area_card.dart';
import 'package:z_speed/l10n/app_localizations.dart';

/// Reusable widget for configuring a vendor's custom delivery map areas (`deliveryFeeAreas`).
///
/// Supports both Polygon/District zones and Circular Radius zones, and can be embedded
/// in both the Vendor Delivery Fee Settings screen and the Admin Vendor Editor.
class VendorDeliveryZonesEditor extends StatelessWidget {
  final List<Map<String, dynamic>> customAreas;
  final double vendorLatitude;
  final double vendorLongitude;
  final ValueChanged<List<Map<String, dynamic>>> onAreasChanged;
  final Color accentColor;

  const VendorDeliveryZonesEditor({
    super.key,
    required this.customAreas,
    required this.vendorLatitude,
    required this.vendorLongitude,
    required this.onAreasChanged,
    this.accentColor = const Color(0xFFF35535),
  });

  LatLng get _defaultCenter => LatLng(
    vendorLatitude != 0.0 ? vendorLatitude : 30.0444,
    vendorLongitude != 0.0 ? vendorLongitude : 31.2357,
  );

  Future<void> _openPolygonEditor(BuildContext context) async {
    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (_) => PolygonZoneMapEditor(
          initialAreas: customAreas,
          initialCenter: _defaultCenter,
        ),
      ),
    );
    if (result != null && context.mounted) {
      onAreasChanged(result);
    }
  }

  Future<void> _addNewCircularAreaOnMap(BuildContext context) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          showRadiusPicker: true,
          initialRadiusKm: 10.0,
          initialLocation: _defaultCenter,
        ),
      ),
    );

    if (result == null || !context.mounted) return;

    final lat = (result['lat'] as num?)?.toDouble();
    final lng = (result['lng'] as num?)?.toDouble();
    final radiusKm = (result['radiusKm'] as num?)?.toDouble() ?? 10.0;
    final address = result['address'] as String? ?? '';

    if (lat == null || lng == null) return;

    _showAreaDetailsDialog(
      context,
      centerLat: lat,
      centerLng: lng,
      radiusKm: radiusKm,
      address: address,
    );
  }

  Future<void> _editAreaLocationOnMap(BuildContext context, int index) async {
    final area = customAreas[index];
    final rawPoly = area['polygon'];
    if (rawPoly is List && rawPoly.length >= 3) {
      await _openPolygonEditor(context);
      return;
    }

    final currentLat =
        (area['centerLat'] as num?)?.toDouble() ?? _defaultCenter.latitude;
    final currentLng =
        (area['centerLng'] as num?)?.toDouble() ?? _defaultCenter.longitude;
    final currentRadius = ((area['radiusKm'] as num?)?.toDouble() ?? 10.0)
        .clamp(1.0, 100.0);
    final currentAddress = area['address'] as String? ?? '';

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          showRadiusPicker: true,
          initialRadiusKm: currentRadius,
          initialLocation: LatLng(currentLat, currentLng),
          initialAddress: currentAddress.isNotEmpty ? currentAddress : null,
        ),
      ),
    );

    if (result == null || !context.mounted) return;

    final lat = (result['lat'] as num?)?.toDouble() ?? currentLat;
    final lng = (result['lng'] as num?)?.toDouble() ?? currentLng;
    final radiusKm = (result['radiusKm'] as num?)?.toDouble() ?? currentRadius;
    final address = (result['address'] as String?)?.isNotEmpty == true
        ? result['address'] as String
        : currentAddress;

    _showAreaDetailsDialog(
      context,
      centerLat: lat,
      centerLng: lng,
      radiusKm: radiusKm,
      address: address,
      editIndex: index,
    );
  }

  void _editAreaDetails(BuildContext context, int index) {
    final area = customAreas[index];
    _showAreaDetailsDialog(
      context,
      centerLat:
          (area['centerLat'] as num?)?.toDouble() ?? _defaultCenter.latitude,
      centerLng:
          (area['centerLng'] as num?)?.toDouble() ?? _defaultCenter.longitude,
      radiusKm: (area['radiusKm'] as num?)?.toDouble() ?? 10.0,
      address: area['address'] as String? ?? '',
      editIndex: index,
    );
  }

  void _deleteArea(int index) {
    final updated = List<Map<String, dynamic>>.from(customAreas)
      ..removeAt(index);
    onAreasChanged(updated);
  }

  void _showAreaDetailsDialog(
    BuildContext context, {
    required double centerLat,
    required double centerLng,
    required double radiusKm,
    required String address,
    int? editIndex,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final existing = editIndex != null ? customAreas[editIndex] : null;
    final isPolygon =
        existing != null &&
        existing['polygon'] is List &&
        (existing['polygon'] as List).length >= 3;

    final nameController = TextEditingController(
      text:
          (isAr
              ? (existing?['nameAr'] as String? ?? existing?['name'] as String?)
              : existing?['name'] as String?) ??
          '',
    );
    final radiusController = TextEditingController(
      text: radiusKm.toStringAsFixed(1),
    );
    final totalFeeController = TextEditingController(
      text:
          existing?['totalFee']?.toString() ??
          existing?['fixedFee']?.toString() ??
          existing?['baseFee']?.toString() ??
          '60.0',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(editIndex != null ? l10n.editArea : l10n.addDeliveryArea),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: l10n.areaNameLabel,
                  hintText: isAr
                      ? 'مثال: المعادي / القاهرة الجديدة'
                      : 'e.g. Maadi / New Cairo Zone',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              if (!isPolygon) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: radiusController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: isAr ? 'نطاق التغطية (كم)' : 'Zone Radius (km)',
                    suffixText: 'km',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: totalFeeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'إجمالي رسوم التوصيل للمنطقة (ج.م)'
                      : 'Total Area Delivery Fee (EGP)',
                  suffixText: 'EGP',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (editIndex != null)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _editAreaLocationOnMap(context, editIndex);
              },
              icon: Icon(Icons.map_outlined, size: 18, color: accentColor),
              label: Text(
                isAr ? 'تعديل على الخريطة' : 'Adjust on Map',
                style: TextStyle(color: accentColor),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppLocalizations.of(ctx)!.cancel,
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final areaName = nameController.text.trim();
              final parsedRadius =
                  (double.tryParse(radiusController.text) ?? radiusKm).clamp(
                    0.5,
                    200.0,
                  );
              final totalFee = double.tryParse(totalFeeController.text) ?? 60.0;

              final areaObj = <String, dynamic>{
                ...?existing,
                'id':
                    existing?['id'] ??
                    'area_${DateTime.now().millisecondsSinceEpoch}',
                'name': areaName.isNotEmpty
                    ? areaName
                    : 'Zone ${editIndex != null ? editIndex + 1 : customAreas.length + 1}',
                if (isAr && areaName.isNotEmpty) 'nameAr': areaName,
                'centerLat': centerLat,
                'centerLng': centerLng,
                'radiusKm': parsedRadius,
                'totalFee': totalFee,
                'fixedFee': totalFee,
                'address': address,
              };

              final updated = List<Map<String, dynamic>>.from(customAreas);
              if (editIndex != null) {
                updated[editIndex] = areaObj;
              } else {
                updated.add(areaObj);
              }
              onAreasChanged(updated);

              Navigator.pop(ctx);
            },
            child: Text(
              AppLocalizations.of(ctx)!.save,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMapPreview(BuildContext context, bool isAr) {
    final polygons = <Polygon>[];
    final circles = <CircleMarker>[];

    for (final area in customAreas) {
      final pts = parsePolygonPoints(area['polygon']);
      if (pts.length >= 3) {
        polygons.add(
          Polygon(
            points: pts,
            color: const Color(0xFFF35535).withValues(alpha: 0.38),
            borderColor: const Color(0xFFD83B1A),
            borderStrokeWidth: 2.0,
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
              color: const Color(0xFFF35535).withValues(alpha: 0.35),
              borderColor: const Color(0xFFD83B1A),
              borderStrokeWidth: 2.0,
            ),
          );
        }
      }
    }

    return Container(
      height: 185,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade200, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 10.2,
              onTap: (_, _) => _openPolygonEditor(context),
            ),
            children: [
              RoutingConfig.tileLayer(context, maxZoom: 19),
              if (circles.isNotEmpty) CircleLayer(circles: circles),
              if (polygons.isNotEmpty) PolygonLayer(polygons: polygons),
            ],
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: ElevatedButton.icon(
              onPressed: () => _openPolygonEditor(context),
              icon: const Icon(Icons.fullscreen_rounded, size: 16),
              label: Text(
                isAr ? 'تعديل الخريطة' : 'Edit Map Zones',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF35535),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF181B26) : Colors.white;
    final textDarkColor =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF2D3748);
    final textMediumColor =
        isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600;
    final emptyBgColor =
        isDark ? const Color(0xFF0F1117) : Colors.grey.shade50;
    final borderColor =
        isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: surfaceColor,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_location_alt_rounded, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.configuredDeliveryAreas,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textDarkColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.areaRulesInfo,
              style: TextStyle(fontSize: 12, color: textMediumColor),
            ),
            const SizedBox(height: 14),

            // Action Buttons for Custom Drawn Polygons & Circular Radius Zones
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openPolygonEditor(context),
                    icon: const Icon(
                      Icons.pentagon_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      isAr ? 'رسم مضلع توصيل مخصص' : 'Draw Custom Polygon Zone',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addNewCircularAreaOnMap(context),
                    icon: Icon(
                      Icons.radar_rounded,
                      size: 18,
                      color: isDark ? const Color(0xFFFF8B5E) : accentColor,
                    ),
                    label: Text(
                      isAr ? 'إضافة منطقة دائرية' : 'Add Circular Zone',
                      style: TextStyle(
                        color: isDark ? const Color(0xFFFF8B5E) : accentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isDark ? const Color(0xFFFF8B5E) : accentColor,
                      backgroundColor: accentColor.withValues(
                        alpha: isDark ? 0.12 : 0.05,
                      ),
                      side: BorderSide(
                        color: isDark ? const Color(0xFFFF8B5E) : accentColor,
                        width: 1.4,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (customAreas.isNotEmpty) _buildMiniMapPreview(context, isAr),

            if (customAreas.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: emptyBgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Center(
                  child: Text(
                    l10n.noAreasConfigured,
                    style: TextStyle(color: textMediumColor, fontSize: 13),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: customAreas.length,
                itemBuilder: (context, index) {
                  return DeliveryAreaCard(
                    area: customAreas[index],
                    onEdit: () => _editAreaDetails(context, index),
                    onEditLocation: () =>
                        _editAreaLocationOnMap(context, index),
                    onDelete: () => _deleteArea(index),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
