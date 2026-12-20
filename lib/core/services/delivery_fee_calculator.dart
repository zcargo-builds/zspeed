import 'dart:math';
import 'package:z_speed/core/enums/driver_enums.dart';
import 'package:z_speed/features/restaurant/model/restaurant.dart';

/// Service for calculating delivery fees based on restaurant configuration.
///
/// Supports three modes:
/// 1. Fixed fee (flat rate)
/// 2. Distance-based with bracket tiers (e.g., 0-3km = 15 EGP, 3-7km = 25 EGP)
/// 3. Distance-based with formula (baseFee + perKmRate × distance)
class DeliveryFeeCalculator {
  DeliveryFeeCalculator._();

  /// Calculate distance in kilometers between two lat/lng points using Haversine formula.
  ///
  /// Returns straight-line distance (not road distance).
  static double calculateDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;

    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadiusKm * c;
  }

  /// Check if a coordinate (lat, lng) lies inside a polygon using the Ray-Casting algorithm.
  ///
  /// Each element of [polygon] may be a `Map` with `'lat'` and `'lng'` keys.
  static bool isPointInPolygon(
    double lat,
    double lng,
    List<dynamic> polygon,
  ) {
    final pts = <({double lat, double lng})>[];
    for (final item in polygon) {
      if (item is Map) {
        final pLat = (item['lat'] as num?)?.toDouble();
        final pLng = (item['lng'] as num?)?.toDouble();
        if (pLat != null && pLng != null) {
          pts.add((lat: pLat, lng: pLng));
        }
      }
    }
    if (pts.length < 3) return false;

    bool inside = false;
    for (int i = 0, j = pts.length - 1; i < pts.length; j = i++) {
      final xi = pts[i].lat;
      final yi = pts[i].lng;
      final xj = pts[j].lat;
      final yj = pts[j].lng;

      final intersect = ((yi > lng) != (yj > lng)) &&
          (lat < (xj - xi) * (lng - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) + xi);
      if (intersect) {
        inside = !inside;
      }
    }
    return inside;
  }

  /// Check if a customer coordinate falls inside a single configured delivery area
  /// (either a polygon boundary or a circular radius).
  static bool isCustomerInArea(
    double customerLat,
    double customerLng,
    Map<String, dynamic> area,
  ) {
    final rawPolygon = area['polygon'];
    if (rawPolygon is List && rawPolygon.length >= 3) {
      return isPointInPolygon(customerLat, customerLng, rawPolygon);
    }

    final centerLat = (area['centerLat'] as num?)?.toDouble() ?? 0.0;
    final centerLng = (area['centerLng'] as num?)?.toDouble() ?? 0.0;
    final radiusKm = (area['radiusKm'] as num?)?.toDouble() ?? 10.0;
    if (centerLat == 0.0 && centerLng == 0.0) return false;

    final distFromCenter = calculateDistanceKm(
      centerLat,
      centerLng,
      customerLat,
      customerLng,
    );
    return distFromCenter <= radiusKm;
  }

  /// Calculate delivery fee based on restaurant settings and customer location.
  ///
  /// Returns fee in the restaurant's currency (typically EGP).
  static double calculateFee({
    required Restaurant restaurant,
    required double customerLat,
    required double customerLng,
    double? distanceKm,
  }) {
    // Use routed distance when provided; otherwise fall back to straight-line.
    final distance = distanceKm ??
        calculateDistanceKm(
          restaurant.latitude,
          restaurant.longitude,
          customerLat,
          customerLng,
        );

    final minFee = restaurant.deliveryFee > 0.0 ? restaurant.deliveryFee : 49.0;

    // Priority 1: Multi-Area map override rules (Polygon or Circular zones)
    if (restaurant.deliveryFeeAreas != null &&
        restaurant.deliveryFeeAreas!.isNotEmpty) {
      for (final area in restaurant.deliveryFeeAreas!) {
        final totalFee = (area['totalFee'] as num?)?.toDouble() ??
            (area['fixedFee'] as num?)?.toDouble() ??
            (area['baseFee'] as num?)?.toDouble() ??
            60.0;

        if (isCustomerInArea(customerLat, customerLng, area)) {
          return totalFee;
        }
      }
    }

    // Priority 2: Standard deliveryFeeMode (Formula, Tiers, or Fixed)
    if (restaurant.deliveryFeeMode == DeliveryFeeMode.distance) {
      if (restaurant.deliveryFeeSubMode == DeliveryFeeSubMode.formula) {
        if (restaurant.deliveryFeeFormula != null) {
          final baseFee = restaurant.deliveryFeeFormula!['baseFee'] ?? 0.0;
          final perKmRate = restaurant.deliveryFeeFormula!['perKmRate'] ??
              restaurant.deliveryFeeFormula!['perKmFee'] ??
              0.0;
          double calculated = baseFee;
          if (perKmRate > 0.0) {
            final baseKm = baseFee / perKmRate;
            if (distance > baseKm) {
              calculated = baseFee + (distance - baseKm) * perKmRate;
            }
          }
          return calculated > minFee ? calculated : minFee;
        }
      } else if (restaurant.deliveryFeeSubMode == DeliveryFeeSubMode.tiers) {
        if (restaurant.deliveryFeeTiers != null &&
            restaurant.deliveryFeeTiers!.isNotEmpty) {
          double tierFee = restaurant.deliveryFee;
          for (final tier in restaurant.deliveryFeeTiers!) {
            final rawMax = tier['maxKm'] ?? tier['maxDist'] ?? 0;
            final maxKm = (rawMax as num).toDouble();
            if (distance <= maxKm) {
              tierFee = ((tier['fee'] ?? 0) as num).toDouble();
              break;
            }
          }
          return tierFee > minFee ? tierFee : minFee;
        }
      }
    }

    if (restaurant.deliveryFeeMode == DeliveryFeeMode.fixed) {
      return restaurant.deliveryFee > 0.0 ? restaurant.deliveryFee : 49.0;
    }

    // Default static delivery fee rule: minimum minFee, plus 7 EGP per km for every km exceeding 7 km
    if (distance > 7.0) {
      return minFee + (distance - 7.0) * 7.0;
    }
    return minFee;
  }

  /// Check if customer is within the restaurant's delivery zone.
  ///
  /// - If `restaurant.deliveryFeeAreas` is non-empty, returns true if the customer
  ///   falls inside at least one configured polygon or circular zone.
  /// - Otherwise, checks if the straight-line distance from the vendor <= `restaurant.deliveryRadiusKm`
  ///   (or returns true if the vendor has not configured coordinates yet).
  static bool isWithinDeliveryRadius({
    required Restaurant restaurant,
    required double customerLat,
    required double customerLng,
  }) {
    if (restaurant.deliveryFeeAreas != null &&
        restaurant.deliveryFeeAreas!.isNotEmpty) {
      for (final area in restaurant.deliveryFeeAreas!) {
        if (isCustomerInArea(customerLat, customerLng, area)) {
          return true;
        }
      }
      return false;
    }

    // If vendor coordinates are not configured, do not block by primary radius
    if (restaurant.latitude == 0.0 && restaurant.longitude == 0.0) {
      return true;
    }

    final distance = calculateDistanceKm(
      restaurant.latitude,
      restaurant.longitude,
      customerLat,
      customerLng,
    );
    return distance <= restaurant.deliveryRadiusKm;
  }

  static double _toRadians(double degrees) {
    return degrees * pi / 180.0;
  }
}
