import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

/// Configuration for free routing services
/// Replace the placeholder keys with your actual API keys
class RoutingConfig {
  // Google Maps standard roadmap tile URL (free view-only via tile server)
  static const String tileUrl =
      'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}';
  static const List<String> tileSubdomains = ['0', '1', '2', '3'];
  static const String userAgentPackageName = 'com.zspeed.app';

  /// Apple / Tesla style Obsidian Night color matrix.
  /// Seamlessly maps Google Maps into a luxury monochromatic dark slate
  /// palette: deep obsidian water (#10151D), midnight slate land (#232837),
  /// clean illuminated steel highways (#353C4D), and crisp silver typography (#98A2B6).
  static const List<double> darkMapColorMatrix = <double>[
    0.70, -1.80, 0.31, 0, 224.0, // R
    0.71, -1.84, 0.31, 0, 236.0, // G
    0.85, -2.06, 0.35, 0, 260.0, // B
    0.00,  0.00, 0.00, 1,   0.0, // A
  ];

  /// Premium Obsidian Night dark mode tile builder (Apple CarPlay / Tesla style).
  static Widget darkMapTileBuilder(
    BuildContext context,
    Widget tileWidget,
    TileImage tile,
  ) {
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(darkMapColorMatrix),
      child: tileWidget,
    );
  }

  /// Returns a [TileLayer] configured for Google Maps with automatic Light/Dark
  /// mode switching based on the current theme brightness.
  static TileLayer tileLayer(
    BuildContext context, {
    double maxZoom = 20,
    bool? isDark,
  }) {
    final dark = isDark ?? (Theme.of(context).brightness == Brightness.dark);
    return TileLayer(
      urlTemplate: tileUrl,
      subdomains: tileSubdomains,
      maxZoom: maxZoom,
      userAgentPackageName: userAgentPackageName,
      tileBuilder: dark ? darkMapTileBuilder : null,
    );
  }

  /// Helper to get the dark mode tile builder for custom TileLayer setups.
  static TileBuilder? tileBuilder(BuildContext context, {bool? isDark}) {
    final dark = isDark ?? (Theme.of(context).brightness == Brightness.dark);
    return dark ? darkMapTileBuilder : null;
  }

  // OpenRouteService - Free tier: 2,000 requests/day
  // Get your free API key at: https://openrouteservice.org/dev/#/signup
  static const String openRouteServiceKey =
      'eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6ImJkYWVhMTQ1ODFmZjQ5MzI4OWY1NDU4YWI3ODc5NjZlIiwiaCI6Im11cm11cjY0In0=';

  // GraphHopper - Free tier: 1,000 requests/day
  // Get your free API key at: https://graphhopper.com/api/1/docs/
  static const String graphHopperKey = 'YOUR_GRAPHHOPPER_KEY';

  // Mapbox - Free tier: 100,000 requests/month
  // Get your free API key at: https://account.mapbox.com/access-tokens/
  static const String mapboxKey =
      'pk.eyJ1IjoibWFuYXJhYmRlbGhhbGltMTM4IiwiYSI6ImNtcTc0dHZjNzA3NjMyc3M5ZXd4bXVzMjkifQ.A6xPzDCgUjER56d7wF07qQ';

  // Enable/disable specific providers (useful for testing or cost control)
  static const bool enableOpenRouteService = true;
  static const bool enableGraphHopper = true;
  static const bool enableMapbox = true;
  static const bool enableOSRM = true; // Completely free, no API key needed
  static const bool enableValhalla = true; // Completely free, no API key needed
  static const bool enableStraightLineFallback =
      false; // Disabled by default - only real routing

  // Request timeout settings (in seconds)
  static const int requestTimeout = 10;
  static const int maxRetries = 2;

  // Default travel mode
  static const String defaultTravelMode = 'driving';

  // Route optimization settings
  static const bool avoidTolls = true;
  static const bool avoidHighways = false;
  static const bool avoidFerries = true;

  /// Get the primary routing provider based on configuration
  static String get primaryProvider {
    if (enableOpenRouteService &&
        openRouteServiceKey != 'YOUR_OPENROUTE_SERVICE_KEY') {
      return 'openrouteservice';
    } else if (enableMapbox && mapboxKey != 'YOUR_MAPBOX_KEY') {
      return 'mapbox';
    } else if (enableGraphHopper && graphHopperKey != 'YOUR_GRAPHHOPPER_KEY') {
      return 'graphhopper';
    } else {
      return 'straightline';
    }
  }

  /// Check if any routing provider is properly configured
  static bool get hasConfiguredProvider {
    return (enableOpenRouteService &&
            openRouteServiceKey != 'YOUR_OPENROUTE_SERVICE_KEY') ||
        (enableGraphHopper && graphHopperKey != 'YOUR_GRAPHHOPPER_KEY') ||
        (enableMapbox && mapboxKey != 'YOUR_MAPBOX_KEY');
  }

  /// Get list of available providers
  static List<String> get availableProviders {
    final providers = <String>[];

    if (enableOpenRouteService &&
        openRouteServiceKey != 'YOUR_OPENROUTE_SERVICE_KEY') {
      providers.add('openrouteservice');
    }
    if (enableGraphHopper && graphHopperKey != 'YOUR_GRAPHHOPPER_KEY') {
      providers.add('graphhopper');
    }
    if (enableMapbox && mapboxKey != 'YOUR_MAPBOX_KEY') {
      providers.add('mapbox');
    }
    if (enableOSRM) {
      providers.add('osrm');
    }
    if (enableValhalla) {
      providers.add('valhalla');
    }
    if (enableStraightLineFallback) {
      providers.add('straightline');
    }

    return providers;
  }
}
