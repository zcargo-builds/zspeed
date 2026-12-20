import 'package:flutter/material.dart';
import 'package:z_speed/l10n/app_localizations.dart';

/// Card widget displaying a custom delivery area rule configured on the map.
class DeliveryAreaCard extends StatelessWidget {
  final Map<String, dynamic> area;
  final VoidCallback onEdit;
  final VoidCallback? onEditLocation;
  final VoidCallback onDelete;

  const DeliveryAreaCard({
    super.key,
    required this.area,
    required this.onEdit,
    this.onEditLocation,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rawNameAr = (area['nameAr'] as String?)?.trim() ?? '';
    final rawNameEn = (area['name'] as String?)?.trim() ?? '';
    final name = isAr && rawNameAr.isNotEmpty
        ? rawNameAr
        : rawNameEn.isNotEmpty
            ? rawNameEn
            : (isAr ? 'منطقة بدون اسم' : 'Unnamed Area');

    final rawPoly = area['polygon'];
    final isPolygon = rawPoly is List && rawPoly.length >= 3;
    final polyCount = isPolygon ? rawPoly.length : 0;

    final radiusKm = (area['radiusKm'] as num?)?.toDouble() ?? 10.0;
    final totalFee = (area['totalFee'] as num?)?.toDouble() ??
        (area['fixedFee'] as num?)?.toDouble() ??
        (area['baseFee'] as num?)?.toDouble() ??
        60.0;
    final address = (area['address'] as String?) ?? '';

    final cardBg = isDark ? const Color(0xFF1E2333) : Colors.white;
    final cardBorder =
        isDark ? const Color(0xFF2A2F40) : const Color(0xFFE0E0E0);
    final titleColor =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF2D2D2D);
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF35535).withValues(
                    alpha: isDark ? 0.15 : 0.1,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPolygon ? Icons.pentagon_outlined : Icons.map_rounded,
                  color: const Color(0xFFF35535),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                    if (address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onEditLocation != null)
                IconButton(
                  icon: const Icon(
                    Icons.edit_location_alt_rounded,
                    color: Color(0xFFF35535),
                    size: 20,
                  ),
                  onPressed: onEditLocation,
                  tooltip: isAr
                      ? 'تعديل المنطقة على الخريطة'
                      : 'Edit Zone on Map',
                ),
              IconButton(
                icon: const Icon(
                  Icons.edit_rounded,
                  color: Colors.blueAccent,
                  size: 20,
                ),
                onPressed: onEdit,
                tooltip: l10n.editArea,
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: onDelete,
                tooltip: l10n.deleteArea,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF2A2F40) : const Color(0xFFE0E0E0),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildBadge(
                icon: isPolygon ? Icons.pentagon_outlined : Icons.radar,
                label: isPolygon
                    ? (isAr
                        ? 'منطقة مضلعة ($polyCount نقاط)'
                        : 'Polygon Zone ($polyCount pts)')
                    : (isAr
                        ? 'القطر: ${radiusKm.toStringAsFixed(0)} كم'
                        : 'Radius: ${radiusKm.toStringAsFixed(0)} km'),
                color: isDark
                    ? const Color(0xFFF35535).withValues(alpha: 0.15)
                    : Colors.red.shade50,
                textColor: const Color(0xFFF35535),
              ),
              _buildBadge(
                icon: Icons.attach_money,
                label: isAr
                    ? 'رسوم التوصيل: ${totalFee.toStringAsFixed(0)} ج.م'
                    : 'Delivery Cost: ${totalFee.toStringAsFixed(0)} EGP',
                color: isDark
                    ? const Color(0xFF38A169).withValues(alpha: 0.15)
                    : Colors.green.shade50,
                textColor: isDark
                    ? const Color(0xFF48BB78)
                    : Colors.green.shade800,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({
    required IconData icon,
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
