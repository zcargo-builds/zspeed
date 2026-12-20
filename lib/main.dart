import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:z_speed/firebase_options.dart';
import 'package:z_speed/core/theme/theme_cubit.dart';
import 'package:z_speed/core/services/fcm_service.dart';
import 'package:z_speed/core/services/crashlytics_service.dart';
import 'package:z_speed/core/services/analytics_service.dart';
import 'package:z_speed/core/services/connectivity_cubit.dart';
import 'package:z_speed/core/injection.dart';
import 'package:z_speed/features/cart/cubit/cart_cubit.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
import 'package:z_speed/features/auth/cubit/auth_state.dart';
import 'package:z_speed/features/auth/model/user_model.dart';
import 'package:z_speed/features/notification/notification.dart';
import 'package:z_speed/features/auth/view/google_registration_screen.dart';
import 'package:z_speed/features/auth/view/login_screen.dart';
import 'package:z_speed/features/auth/view/account_blocked_screen.dart';
import 'package:z_speed/main_app.dart';
import 'package:z_speed/components/no_internet_screen.dart';
import 'package:z_speed/features/admin/view/admin_app_screen.dart';
import 'package:z_speed/features/driver/view/driver_app_screen.dart';
import 'package:z_speed/features/restaurant_owner/view/restaurant_hub_screen.dart';
import 'package:z_speed/features/order/view/order_tracking_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:z_speed/features/customer/view/vendor_menu_page.dart';
import 'package:z_speed/features/customer/view/customer_app_screen.dart';
import 'package:z_speed/components/promo_code_dialog.dart';
import 'package:z_speed/components/broadcast_banner_dialog.dart';
import 'package:z_speed/core/theme/dark_mode.dart';
import 'package:z_speed/core/theme/light_mode.dart';
import 'package:z_speed/features/admin/model/admin_theme.dart';
import 'package:z_speed/features/shared/widgets/pending_account_overlay.dart';
import 'package:z_speed/features/auth/widgets/name_dialog.dart';
import 'package:z_speed/features/auth/widgets/phone_verification_dialog.dart';
import 'package:z_speed/core/constants/app_routes.dart';
import 'package:z_speed/core/navigation/navigation.dart';
import 'package:z_speed/features/pharmacy_chat/view/pharmacy_chat_screen.dart';
import 'package:z_speed/features/pharmacy_chat/cubit/pharmacy_chat_cubit.dart';
import 'package:z_speed/features/admin/datasource/settings_datasource.dart';
import 'package:z_speed/features/shared/view/maintenance_screen.dart';
import 'package:z_speed/core/utils/app_version_helper.dart';
import 'package:z_speed/features/shared/view/force_update_screen.dart';
import 'package:z_speed/features/shared/widgets/flexible_update_dialog.dart';
import 'package:z_speed/features/onboarding/view/onboarding_screen.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:z_speed/features/customer/model/saved_address.dart';

// Localization
import 'package:z_speed/l10n/app_localizations.dart';

import 'package:z_speed/core/localization/locale_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Top-level function for handling FCM background messages.
/// Must be a top-level function (not a method).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  debugPrint('Handling background message: ${message.messageId}');
  debugPrint('Title: ${message.notification?.title}');
  debugPrint('Body: ${message.notification?.body}');
  // Background processing can be added here
}

Future<void> main() async {
  // Global error zone (Phase 8.10)
  // Catches all async errors that escape the Flutter framework
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Load app version dynamically from native configurations
      await AppVersionHelper.loadVersionInfo();

      // Clear image cache on startup to avoid loading corrupted cached files/images
      try {
        await DefaultCacheManager().emptyCache();
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
        debugPrint('Successfully cleared image cache on startup.');
      } catch (e) {
        debugPrint('Failed to clear image cache: $e');
      }

      try {
        // 1. Load environment variables first (needed by Firebase options)
        await dotenv.load(fileName: "assets/env");

        // 2. Initialize Firebase before DI (DI registers FirebaseAuth/Firestore instances)
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }

        // Configure App Check for mobile, disable for Web local development
        try {
          if (!kIsWeb) {
            await FirebaseAppCheck.instance.activate(
              providerAndroid: kDebugMode
                  ? const AndroidDebugProvider()
                  : const AndroidPlayIntegrityProvider(),
              providerApple: kDebugMode
                  ? const AppleDebugProvider()
                  : const AppleDeviceCheckProvider(),
            );
          }
        } catch (e) {
          debugPrint('App Check activation failed (non-fatal): $e');
        }
        // 3. Initialize Google Sign In (must be called once before authenticate())
        if (!kIsWeb) {
          await GoogleSignIn.instance.initialize();
        }

        // 4. Now configure DI (safe to access Firebase instances)
        await configureDependencies();
      } catch (e, st) {
        debugPrint('INIT ERROR: $e\n$st');
        // Show a visible error screen instead of a silent white screen
        runApp(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Failed to initialize app:\n$e',
                    style: const TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        );
        return;
      }

      // Initialize Crashlytics (Phase 8.10) — not supported on web
      if (!kIsWeb) {
        await CrashlyticsService.init();
      }

      // Configure Firestore offline persistence (Phase 8.10)
      // Avoid offline persistence on Web to prevent IndexedDB hanging issues during auth.
      if (!kIsWeb) {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: 100 * 1024 * 1024, // 100 MB
        );
      }

      // Register FCM background message handler — not supported on web
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }

      final prefs = await SharedPreferences.getInstance();
      final savedLangCode = prefs.getString('selected_language');

      runApp(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => getIt<CartCubit>()),
            BlocProvider(create: (_) => getIt<ConnectivityCubit>()),
            BlocProvider(create: (_) => getIt<AuthCubit>()),
            BlocProvider(create: (_) => LocaleCubit(prefs, savedLangCode)),
            BlocProvider(create: (_) => getIt<ThemeCubit>()),
          ],
          child: const MyApp(),
        ),
      );
    },
    (error, stackTrace) {
      // Catch all uncaught async errors
      debugPrint('Uncaught error: $error\n$stackTrace');
      if (!kIsWeb) {
        CrashlyticsService.recordError(error, stackTrace, fatal: true);
      }
    },
  );
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Set to true to bypass maintenance mode locally (e.g. during development/testing).
/// Toggle or uncomment this to bypass the maintenance screen.
const bool bypassMaintenanceMode = kDebugMode;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authCubit = context.read<AuthCubit>();

    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.isAuthenticated != current.isAuthenticated,
      listener: (context, state) {
        // User signed out OR logged in — pop everything pushed on top
        // of AuthWrapper so the root rebuilds cleanly.
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      },
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return MaterialApp(
                navigatorKey: navigatorKey,
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                debugShowCheckedModeBanner: false,
                title: 'Z Speed Delivery Service',
                theme: lightMode,
                darkTheme: darkMode,
                themeMode: themeMode,
                home: const AuthWrapper(),
                builder: (context, child) {
                  AdminTheme.update(Theme.of(context).brightness == Brightness.dark);
                  return BlocBuilder<ConnectivityCubit, ConnectivityStatus>(
                    builder: (context, status) {
                      if (status == ConnectivityStatus.offline) {
                        return const NoInternetScreen();
                      }
                      return StreamBuilder<
                        DocumentSnapshot<Map<String, dynamic>>
                      >(
                        stream: getIt<SettingsDatasource>().watchAppSettings(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            debugPrint(
                              '[VersionCheck] Firestore Stream Error: ${snapshot.error}',
                            );
                          }
                          final settingsData = snapshot.data?.data() ?? {};
                          final maintenanceActive =
                              settingsData['maintenanceMode'] as bool? ?? false;
                          final minRequiredVersion =
                              settingsData['minRequiredVersion'] as String? ??
                              '1.0.0';
                          final updateUrl = AppVersionHelper.getUpdateUrl(
                            settingsData,
                          );

                          debugPrint(
                            '[VersionCheck] Current Version: ${AppVersionHelper.currentVersion}, Min Required: $minRequiredVersion, Latest: ${settingsData['latestVersion']}, isOlder: ${AppVersionHelper.isOlder(AppVersionHelper.currentVersion, minRequiredVersion)}',
                          );

                          final user = context.watch<AuthCubit>().state.user;
                          final isAdmin =
                              user != null &&
                              (user.type == UserType.admin ||
                                  user.type == UserType.superAdmin);

                          if (bypassMaintenanceMode) {
                            return child ?? const SizedBox.shrink();
                          }

                          // 1. Check for Critical/Force Update
                          if (AppVersionHelper.isOlder(
                                AppVersionHelper.currentVersion,
                                minRequiredVersion,
                              ) &&
                              !isAdmin) {
                            return ForceUpdateScreen(updateUrl: updateUrl);
                          }

                          // 2. Check for Maintenance Mode
                          if (maintenanceActive && !isAdmin) {
                            return const MaintenanceScreen();
                          }
                          return child ?? const SizedBox.shrink();
                        },
                      );
                    },
                  );
                },
                routes: AppRoutes.routeMap,
                navigatorObservers: [
                  AnalyticsService.observer,
                ], // Phase 8.10: Screen tracking
                onGenerateRoute: (settings) {
                  return RouteGuard.onGenerateRoute(settings, authCubit);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _initialCheckDone = false;
  bool _onboardingCompleted = false;
  bool _initialLocationSet = false;

  static const Duration _minSplashDuration = Duration(milliseconds: 2500);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = getIt<SharedPreferences>();
      final isCompleted = prefs.getBool('onboarding_completed') ?? false;
      final isLocationSet = prefs.getBool('initial_location_set') ?? false;

      // Both the auth check AND the minimum splash duration must complete
      // before we dismiss the splash screen.
      await Future.wait([
        context.read<AuthCubit>().checkAuthStatus(),
        Future.delayed(_minSplashDuration),
      ]);
      if (mounted) {
        setState(() {
          _onboardingCompleted = isCompleted || kIsWeb;
          _initialLocationSet = isLocationSet || kIsWeb;
          _initialCheckDone = true;
        });
        _checkFlexibleUpdate();
      }
    });
  }

  Future<void> _checkFlexibleUpdate() async {
    if (AppVersionHelper.wasFlexibleUpdatePrompted) return;
    AppVersionHelper.wasFlexibleUpdatePrompted = true;

    try {
      final settings = await getIt<SettingsDatasource>().getSettings();
      final latestVersion = settings['latestVersion'] as String? ?? '1.0.0';
      final minRequiredVersion =
          settings['minRequiredVersion'] as String? ?? '1.0.0';
      final updateUrl = AppVersionHelper.getUpdateUrl(settings);

      final current = AppVersionHelper.currentVersion;

      // Only prompt if current version is older than latestVersion, but not older than minRequiredVersion
      if (AppVersionHelper.isOlder(current, latestVersion) &&
          !AppVersionHelper.isOlder(current, minRequiredVersion)) {
        final prefs = await SharedPreferences.getInstance();
        final dismissedKey = 'dismissed_update_$latestVersion';
        final isDismissed = prefs.getBool(dismissedKey) ?? false;

        if (!isDismissed && mounted) {
          showDialog(
            context: context,
            barrierDismissible: true,
            builder: (context) => FlexibleUpdateDialog(
              latestVersion: latestVersion,
              updateUrl: updateUrl,
              onLaterPressed: () async {
                await prefs.setBool(dismissedKey, true);
              },
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking flexible update: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;

    // Show splash only during the one-time initial auth check.
    // During login/register the LoginPage stays mounted so it can
    // display its own spinner and show error SnackBars.
    if (!_initialCheckDone) {
      return const SplashScreen();
    }

    if (!_onboardingCompleted) {
      return OnboardingScreen(
        onCompleted: () {
          setState(() {
            _onboardingCompleted = true;
          });
        },
        onLoginSignup: () {
          setState(() {
            _onboardingCompleted = true;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            navigatorKey.currentState?.pushNamed(AppRoutes.login);
          });
        },
      );
    }

    // Prompt user to set their delivery location on first launch
    final isNonCustomerRole =
        authState.user != null && authState.user!.type != UserType.customer;
    if (!_initialLocationSet && !isNonCustomerRole) {
      return MapLocationPicker(
        enforceDeliveryZone: true,
        onLocationConfirmed: (result) async {
          final lat = (result['lat'] as num?)?.toDouble() ?? 0.0;
          final lng = (result['lng'] as num?)?.toDouble() ?? 0.0;
          final address = (result['address'] as String?) ?? '';

          final prefs = getIt<SharedPreferences>();
          await prefs.setBool('initial_location_set', true);
          await prefs.setDouble('initial_user_lat', lat);
          await prefs.setDouble('initial_user_lng', lng);
          await prefs.setString('initial_user_address', address);

          if (!context.mounted) return;
          final authCubit = context.read<AuthCubit>();
          if (authCubit.currentUser != null &&
              authCubit.currentUser!.type == UserType.customer &&
              authCubit.currentUser!.savedAddresses.isEmpty) {
            await authCubit.addSavedAddress(
              SavedAddress(
                id: 'default_${DateTime.now().millisecondsSinceEpoch}',
                label: 'HOME',
                address: address,
                latitude: lat,
                longitude: lng,
              ),
            );
          }

          if (mounted) {
            setState(() {
              _initialLocationSet = true;
            });
          }
        },
      );
    }

    if (authState.isBlocked) {
      return const AccountBlockedScreen();
    }

    if (authState.needsRoleSelection) {
      return GoogleRegistrationScreen(
        pendingUser: authState.pendingGoogleUser!,
      );
    }

    if (!authState.isAuthenticated) {
      return const LoginPage();
    }

    // User is authenticated - provide NotificationViewModel
    return AuthenticatedApp(currentUser: authState.user!);
  }
}

/// Wrapper for authenticated users - provides NotificationViewModel and initializes FCM
class AuthenticatedApp extends StatefulWidget {
  final AppUser currentUser;

  const AuthenticatedApp({super.key, required this.currentUser});

  @override
  State<AuthenticatedApp> createState() => _AuthenticatedAppState();
}

class _AuthenticatedAppState extends State<AuthenticatedApp> {
  final FcmService _fcmService = FcmService();
  late NotificationCubit _notificationCubit;
  StreamSubscription? _bannerNotifSub;
  final Set<String> _shownBannerIdsThisSession = {};
  bool _postLoginPromptsCompleted = false;

  @override
  void initState() {
    super.initState();

    // Initialize NotificationCubit synchronously so it's available in build().
    _notificationCubit = getIt<NotificationCubit>(
      param1: widget.currentUser.id,
    );

    _listenForBannerNotifications();

    // Kick off async FCM setup separately.
    _initializeNotifications();

    // Check if customer needs name or phone verification (post-login prompts).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPostLoginPrompts();
    });
  }

  void _listenForBannerNotifications() {
    _bannerNotifSub?.cancel();
    _bannerNotifSub = _notificationCubit.stream.listen((state) {
      if (!_postLoginPromptsCompleted || !mounted) return;
      _checkUnreadNotificationsForBanner(state.notifications);
    });
  }

  /// Show name dialog (if needed) then phone verification dialog (if needed)
  /// for customer users who signed in via phone (no name) or email (no phone).
  Future<void> _showPostLoginPrompts() async {
    if (!mounted) return;
    final authCubit = context.read<AuthCubit>();

    // 1. Name dialog for phone-signup users with empty name
    if (authCubit.state.needsName) {
      await NameDialog.show(context);
      if (!mounted) return;
    }

    // 2. Phone verification for email-signup customers without phone
    if (authCubit.state.customerNeedsPhone) {
      final prefs = await SharedPreferences.getInstance();
      final skippedKey = 'phone_verification_skipped_${widget.currentUser.id}';
      final hasSkipped = prefs.getBool(skippedKey) ?? false;
      if (!hasSkipped) {
        if (!mounted) return;
        final verified = await PhoneVerificationDialog.show(context);
        if (verified == false) {
          await prefs.setBool(skippedKey, true);
        }
      }
    }

    // 3. Ensure customer has their initial delivery location set/synced
    if (widget.currentUser.type == UserType.customer &&
        (authCubit.currentUser?.savedAddresses.isEmpty ?? true)) {
      final prefs = await SharedPreferences.getInstance();
      final savedLat = prefs.getDouble('initial_user_lat');
      final savedLng = prefs.getDouble('initial_user_lng');
      final savedAddress = prefs.getString('initial_user_address') ?? '';

      if (savedLat != null &&
          savedLng != null &&
          (savedLat != 0.0 || savedLng != 0.0) &&
          savedAddress.isNotEmpty) {
        await authCubit.addSavedAddress(
          SavedAddress(
            id: 'default_${DateTime.now().millisecondsSinceEpoch}',
            label: 'HOME',
            address: savedAddress,
            latitude: savedLat,
            longitude: savedLng,
          ),
        );
      } else if (!kIsWeb) {
        final userLocationKey = 'initial_location_set_${widget.currentUser.id}';
        final alreadyPrompted = prefs.getBool(userLocationKey) ?? false;
        if (!alreadyPrompted && mounted) {
          final result = await Navigator.of(context).push<Map<String, dynamic>>(
            MaterialPageRoute(
              builder: (_) =>
                  const MapLocationPicker(enforceDeliveryZone: true),
            ),
          );
          await prefs.setBool(userLocationKey, true);
          await prefs.setBool('initial_location_set', true);

          if (result != null) {
            final lat = (result['lat'] as num?)?.toDouble() ?? 0.0;
            final lng = (result['lng'] as num?)?.toDouble() ?? 0.0;
            final address = (result['address'] as String?) ?? '';
            if (lat != 0.0 || lng != 0.0) {
              await prefs.setDouble('initial_user_lat', lat);
              await prefs.setDouble('initial_user_lng', lng);
              await prefs.setString('initial_user_address', address);
              await authCubit.addSavedAddress(
                SavedAddress(
                  id: 'default_${DateTime.now().millisecondsSinceEpoch}',
                  label: 'HOME',
                  address: address,
                  latitude: lat,
                  longitude: lng,
                ),
              );
            }
          }
        }
      }
    }

    if (!mounted) return;
    _postLoginPromptsCompleted = true;
    await _checkAndShowStartupBanner();
  }

  Future<void> _checkAndShowStartupBanner() async {
    if (!mounted) return;
    final user = context.read<AuthCubit>().state.user ?? widget.currentUser;
    // Skip showing customer promo popups inside the Admin dashboard itself
    if (user.type == UserType.admin || user.type == UserType.superAdmin) {
      return;
    }

    // 1. Check unread notifications in NotificationCubit first
    final shownFromNotif = await _checkUnreadNotificationsForBanner(
      _notificationCubit.state.notifications,
    );
    if (shownFromNotif) return;

    // 2. Also check active startup banner in sys_settings/app_settings
    try {
      final settings = await getIt<SettingsDatasource>().getSettings();
      final rawBanner = settings['latestStartupBanner'];
      if (rawBanner is! Map) return;
      final bannerMap = Map<String, dynamic>.from(rawBanner);
      if (bannerMap['active'] != true) return;

      // Audience check
      final targetAudience = (bannerMap['targetAudience'] as String?) ?? 'all';
      if (targetAudience == 'specific_user') {
        final targetUid =
            (bannerMap['targetUserId'] as String?)?.trim().toLowerCase() ?? '';
        if (targetUid.isEmpty) return;
        final matchesId = user.id.toLowerCase() == targetUid;
        final matchesEmail = user.email.toLowerCase() == targetUid;
        final matchesPhone = (user.phone ?? '')
            .replaceAll(RegExp(r'\s+'), '')
            .toLowerCase()
            .contains(targetUid.replaceAll(RegExp(r'\s+'), ''));
        if (!matchesId && !matchesEmail && !matchesPhone) return;
      } else if (targetAudience != 'all' && user.type.name != targetAudience) {
        return;
      }

      final banner = BroadcastBannerData.fromMap(bannerMap);
      if (banner.hideWhenExpired && banner.isExpired) return;
      final showEveryLaunch = bannerMap['showEveryLaunch'] == true;

      if (_shownBannerIdsThisSession.contains(banner.id)) return;

      final prefs = await SharedPreferences.getInstance();
      final seenKey = 'seen_startup_banner_${user.id}_${banner.id}';
      if (!showEveryLaunch && (prefs.getBool(seenKey) ?? false)) {
        return;
      }

      _shownBannerIdsThisSession.add(banner.id);
      await prefs.setBool(seenKey, true);

      if (!mounted) return;
      _presentBannerDialog(banner, {
        'screen': banner.targetScreen,
        'promoCode': ?banner.promoCode,
        'targetEntityId': ?banner.targetEntityId,
      });
    } catch (e) {
      debugPrint('Error checking startup banner: $e');
    }
  }

  Future<bool> _checkUnreadNotificationsForBanner(
    List<AppNotification> notifications,
  ) async {
    if (!mounted) return false;
    final user = context.read<AuthCubit>().state.user ?? widget.currentUser;
    if (user.type == UserType.admin || user.type == UserType.superAdmin) {
      return false;
    }

    for (final n in notifications) {
      if (!n.isBroadcastBanner) continue;
      final bannerId = n.data['bannerId'] ?? n.id;
      if (_shownBannerIdsThisSession.contains(bannerId)) continue;

      final showEveryLaunch = n.data['showEveryLaunch'] == 'true';
      final prefs = await SharedPreferences.getInstance();
      final seenKey = 'seen_startup_banner_${user.id}_$bannerId';
      final alreadySeen = prefs.getBool(seenKey) ?? false;

      if (alreadySeen && (!showEveryLaunch || n.read)) {
        continue;
      }

      final banner = BroadcastBannerData.fromMap({
        'bannerId': bannerId,
        'title': n.title,
        'body': n.body,
        'titleAr': n.titleAr,
        'bodyAr': n.bodyAr,
        'imageUrl': n.imageUrl,
        'data': n.data,
      }, fallbackId: n.id);
      if (banner.hideWhenExpired && banner.isExpired) continue;

      _shownBannerIdsThisSession.add(bannerId);
      await prefs.setBool(seenKey, true);

      if (!mounted) return false;
      _presentBannerDialog(
        banner,
        n.data,
        onDismissOrAction: () {
          if (!n.read) {
            _notificationCubit.markAsRead(n.id);
          }
        },
      );
      return true;
    }
    return false;
  }

  void _presentBannerDialog(
    BroadcastBannerData banner,
    Map<String, dynamic> data, {
    VoidCallback? onDismissOrAction,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dialogCtx = navigatorKey.currentContext ?? context;
      if (!mounted) return;
      BroadcastBannerDialog.show(
        dialogCtx,
        banner: banner,
        onClose: onDismissOrAction,
        onActionTap: () {
          final targetScreen = banner.targetScreen;
          if (targetScreen != 'none' ||
              (banner.promoCode != null && banner.promoCode!.isNotEmpty)) {
            _executeNotificationNavigation({
              ...data,
              'screen': targetScreen != 'none'
                  ? targetScreen
                  : (banner.promoCode != null && banner.promoCode!.isNotEmpty
                        ? 'promo_code'
                        : 'none'),
              'promoCode': ?banner.promoCode,
              'targetEntityId': ?banner.targetEntityId,
            });
          } else {
            // Default "Order Now" action for customer: open restaurant browse
            final user =
                context.read<AuthCubit>().state.user ?? widget.currentUser;
            if (user.type == UserType.customer) {
              navigatorKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => BlocProvider<NotificationCubit>.value(
                    value: _notificationCubit,
                    child: const CustomerApp(vendorType: VendorType.restaurant),
                  ),
                ),
              );
            }
          }
        },
      );
    });
  }

  Future<void> _initializeNotifications() async {
    // Initialize FCM
    await _fcmService.initialize(widget.currentUser.id);

    // Phase 11: Subscribe to role-specific topics
    if (widget.currentUser.type == UserType.driver) {
      await _fcmService.subscribeToTopic('driver_orders');
    }

    // Set up message handlers
    _fcmService.setupMessageHandlers(
      onForeground: (message) {
        debugPrint('Foreground message: ${message.notification?.title}');
        if (mounted && message.data['showAsBanner'] == 'true') {
          final banner = BroadcastBannerData.fromMap({
            'title': message.notification?.title,
            'body': message.notification?.body,
            'imageUrl':
                message.notification?.android?.imageUrl ??
                message.notification?.apple?.imageUrl ??
                message.data['imageUrl'],
            ...message.data,
          });
          _shownBannerIdsThisSession.add(banner.id);
          _presentBannerDialog(banner, message.data);
          return;
        }
        if (mounted && message.notification != null) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.notification!.title ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(message.notification!.body ?? ''),
                ],
              ),
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Open',
                onPressed: () {
                  _handleNotificationNavigation(message.data);
                },
              ),
            ),
          );
        }
      },
      onMessageTap: (message) {
        debugPrint('Message tapped: ${message.data}');
        _handleNotificationNavigation({
          'title': ?message.notification?.title,
          'body': ?message.notification?.body,
          'imageUrl':
              ?(message.notification?.android?.imageUrl ??
              message.notification?.apple?.imageUrl),
          ...message.data,
        });
      },
    );

    // Check for cold-start notification tap
    final initialMessage = await _fcmService.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('App opened from notification: ${initialMessage.data}');
      _handleNotificationNavigation({
        'title': ?initialMessage.notification?.title,
        'body': ?initialMessage.notification?.body,
        'imageUrl':
            ?(initialMessage.notification?.android?.imageUrl ??
            initialMessage.notification?.apple?.imageUrl),
        ...initialMessage.data,
      });
    }
  }

  void _handleNotificationNavigation(Map<String, dynamic> data) {
    if (data['showAsBanner'] == 'true') {
      final banner = BroadcastBannerData.fromMap(data);
      _shownBannerIdsThisSession.add(banner.id);
      _presentBannerDialog(banner, data);
      return;
    }
    _executeNotificationNavigation(data);
  }

  void _executeNotificationNavigation(Map<String, dynamic> data) {
    final screen = data['screen'] as String?;
    final orderId = data['orderId'] as String?;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (screen) {
        case 'promo_code':
          final code =
              (data['promoCode'] ?? data['code'] ?? data['targetEntityId'])
                  ?.toString();
          if (code != null && code.isNotEmpty) {
            final navCtx = navigatorKey.currentContext;
            if (navCtx != null) {
              DateTime? expiresAt;
              final expiresRaw = data['expiresAt'] ?? data['validUntil'];
              if (expiresRaw is String) {
                expiresAt = DateTime.tryParse(expiresRaw);
              }
              PromoCodeDialog.show(navCtx, code, expiresAt: expiresAt);
            }
          }
          break;
        case 'vendor':
        case 'restaurant':
          final vendorId =
              (data['targetEntityId'] ??
                      data['vendorId'] ??
                      data['restaurantId'])
                  ?.toString();
          if (vendorId != null && vendorId.isNotEmpty) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => RestaurantMenuPage(restaurantId: vendorId),
              ),
            );
          }
          break;
        case 'custom_url':
        case 'url':
          final urlStr =
              (data['targetEntityId'] ?? data['url'] ?? data['custom_url'])
                  as String?;
          if (urlStr != null && urlStr.isNotEmpty) {
            final uri = Uri.tryParse(urlStr);
            if (uri != null) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
          break;
        case 'pharmacy_chat':
          final chatId = data['chatId'] as String?;
          final requestId = data['requestId'] as String?;
          final pharmacyName =
              data['pharmacyName'] as String? ?? 'Pharmacy Support';
          if (chatId != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => PharmacyChatCubit(),
                  child: PharmacyChatScreen(
                    chatId: chatId,
                    requestId: requestId,
                    pharmacyName: pharmacyName,
                  ),
                ),
              ),
            );
          }
          break;
        case 'order_detail':
        case 'order_tracking':
        case 'vendor_order_detail':
          if (orderId != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => OrderTrackingScreen(orderId: orderId),
              ),
            );
          }
          break;
        case 'admin_applications':
        case 'admin_application_detail':
          navigatorKey.currentState?.pushNamed('/admin');
          break;
        case 'delivery_request':
          // الـ driver يشوف الـ request في الـ dashboard
          break;
        default:
          if (orderId != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => OrderTrackingScreen(orderId: orderId),
              ),
            );
          }
      }
    });
  }

  @override
  void didUpdateWidget(AuthenticatedApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.id != widget.currentUser.id) {
      _bannerNotifSub?.cancel();
      _fcmService.dispose();
      _notificationCubit.cancelStreams();
      _notificationCubit = getIt<NotificationCubit>(
        param1: widget.currentUser.id,
      );
      _listenForBannerNotifications();
      _initializeNotifications();
    }
  }

  @override
  void dispose() {
    _bannerNotifSub?.cancel();
    _fcmService.dispose();
    _notificationCubit.cancelStreams();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Route users to role-specific dashboards
    // Read from AuthCubit directly so routing reacts to auth state changes.
    final user = context.watch<AuthCubit>().state.user ?? widget.currentUser;
    final appContent = switch (user.type) {
      UserType.superAdmin || UserType.admin => const AdminApp(),
      UserType.driver => const PendingAccountOverlay(child: DriverApp()),
      UserType.vendor => const PendingAccountOverlay(child: MainDashboard()),
      UserType.customer => MainApp(currentUser: user),
    };

    return BlocProvider<NotificationCubit>.value(
      value: _notificationCubit,
      child: appContent,
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _revealController;
  late final AnimationController _loopController;

  // Stage 1: Medallion & Fox Emblem Reveal
  late final Animation<double> _medallionScale;
  late final Animation<double> _medallionOpacity;
  late final Animation<double> _logoSweep;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoTilt;

  // Dual staggered shockwave ripples
  late final Animation<double> _wave1Scale;
  late final Animation<double> _wave1Opacity;
  late final Animation<double> _wave2Scale;
  late final Animation<double> _wave2Opacity;

  // Stage 2: Specular metallic light glint across the emblem
  late final Animation<double> _shimmerSweep;

  // Stage 3: Staggered typography, laser line, and glassmorphic pill
  late final Animation<double> _laserWidth;
  late final Animation<double> _laserOpacity;
  late final Animation<double> _pillOpacity;
  late final Animation<Offset> _pillSlide;
  late final Animation<double> _footerOpacity;

  @override
  void initState() {
    super.initState();

    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    _medallionOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.0, 0.30, curve: Curves.easeOut),
    );

    _medallionScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.72, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 70,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 30,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.0, 0.48),
      ),
    );

    // Feathered diagonal reveal of the fox mark
    _logoSweep = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.06, 0.52, curve: Curves.easeInOutCubic),
    );

    _logoScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.65, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOutQuart)),
        weight: 68,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.06, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 32,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.05, 0.56),
      ),
    );

    _logoTilt = Tween<double>(begin: -0.08, end: 0.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.05, 0.52, curve: Curves.easeOutBack),
      ),
    );

    // Primary shockwave
    _wave1Scale = Tween<double>(begin: 0.85, end: 1.95).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.20, 0.72, curve: Curves.easeOutQuart),
      ),
    );
    _wave1Opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 0.45), weight: 20),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.45, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 80,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.20, 0.72),
      ),
    );

    // Secondary trailing shockwave
    _wave2Scale = Tween<double>(begin: 0.85, end: 2.25).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.30, 0.86, curve: Curves.easeOutQuart),
      ),
    );
    _wave2Opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 0.28), weight: 20),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.28, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 80,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.30, 0.86),
      ),
    );

    // Specular light glint across the fox icon
    _shimmerSweep = Tween<double>(begin: -1.4, end: 2.4).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.38, 0.85, curve: Curves.easeInOutSine),
      ),
    );

    // Laser horizon line
    _laserWidth = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.50, 0.84, curve: Curves.easeOutExpo),
    );
    _laserOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.48, 0.75, curve: Curves.easeOut),
    );

    // Tagline glass capsule
    _pillOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.58, 0.88, curve: Curves.easeOut),
    );
    _pillSlide = Tween<Offset>(
      begin: const Offset(0, 0.45),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.58, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    // Bottom luxury progress bar
    _footerOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.66, 0.96, curve: Curves.easeOut),
    );

    _revealController.forward();
  }

  @override
  void dispose() {
    _revealController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredTitle(Color primary, Color goldAccent) {
    const String brandWord = 'SPEED';
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Hero 'Z' emblem character
        _buildAnimatedChar(
          index: 0,
          total: brandWord.length + 1,
          child: ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [goldAccent, primary, const Color(0xFFD9381E)],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(bounds),
            child: Text(
              'Z',
              style: TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w900,
                fontFamily: 'Cairo',
                height: 1.05,
                shadows: [
                  Shadow(
                    color: primary.withValues(alpha: 0.55),
                    blurRadius: 24,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Staggered 'S P E E D' characters
        ...List.generate(brandWord.length, (i) {
          return _buildAnimatedChar(
            index: i + 1,
            total: brandWord.length + 1,
            child: Padding(
              padding: EdgeInsets.only(right: i == brandWord.length - 1 ? 0 : 2.5),
              child: Text(
                brandWord[i],
                style: const TextStyle(
                  color: Color(0xFFF8FAFC),
                  fontSize: 35,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Cairo',
                  height: 1.05,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAnimatedChar({
    required int index,
    required int total,
    required Widget child,
  }) {
    final double start = 0.34 + (index * 0.045);
    final double end = (start + 0.28).clamp(0.0, 1.0);
    final double progress = Interval(
      start,
      end,
      curve: Curves.easeOutCubic,
    ).transform(_revealController.value);

    return Opacity(
      opacity: progress.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1.0 - progress) * 18.0),
        child: Transform.scale(
          scale: 0.88 + (0.12 * progress),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color obsidianTop = Color(0xFF111420);
    const Color obsidianMid = Color(0xFF0A0C12);
    const Color obsidianBottom = Color(0xFF06070B);
    const Color primary = Color(0xFFF35535);
    const Color secondary = Color(0xFFFF8C42);
    const Color goldAccent = Color(0xFFFFB36B);

    return Scaffold(
      backgroundColor: obsidianBottom,
      body: AnimatedBuilder(
        animation: Listenable.merge([_revealController, _loopController]),
        builder: (context, _) {
          final loopAngle = _loopController.value * 2 * math.pi;
          final breath = math.sin(loopAngle);
          final floatY = _revealController.isCompleted ? breath * 3.5 : 0.0;

          return Stack(
            alignment: Alignment.center,
            children: [
              // 1. Deep Obsidian-Midnight Gradient Canvas
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.0, -0.15),
                      radius: 1.15,
                      colors: [obsidianTop, obsidianMid, obsidianBottom],
                      stops: [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),

              // 2. Subtle Precision Perspective Grid & Concentric Radar Mesh
              Positioned.fill(
                child: Opacity(
                  opacity: (_medallionOpacity.value * 0.35).clamp(0.0, 1.0),
                  child: CustomPaint(
                    painter: _LuxuryBackdropPainter(
                      revealProgress: _revealController.value,
                      breath: breath,
                      primaryColor: primary,
                    ),
                  ),
                ),
              ),

              // 3. Ambient Dual Aurora Glow Orbs
              Positioned(
                top: MediaQuery.sizeOf(context).height * 0.22 + (breath * 8),
                child: Transform.scale(
                  scale: 0.85 + (_logoSweep.value * 0.25) + (breath * 0.04),
                  child: Opacity(
                    opacity: (_medallionOpacity.value * 0.32).clamp(0.0, 1.0),
                    child: Container(
                      width: 340,
                      height: 340,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            primary.withValues(alpha: 0.60),
                            secondary.withValues(alpha: 0.20),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.48, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Center Emblem, Staggered Brand Title & Luxury Tagline Pill
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Medallion Assembly
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Shockwave Ripple 1
                          if (_wave1Opacity.value > 0.01)
                            Transform.scale(
                              scale: _wave1Scale.value,
                              child: Opacity(
                                opacity: _wave1Opacity.value,
                                child: Container(
                                  width: 132,
                                  height: 132,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: primary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Shockwave Ripple 2
                          if (_wave2Opacity.value > 0.01)
                            Transform.scale(
                              scale: _wave2Scale.value,
                              child: Opacity(
                                opacity: _wave2Opacity.value,
                                child: Container(
                                  width: 132,
                                  height: 132,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: goldAccent,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Orbital Precision Arcs & Rotating Comet Ring
                          Transform.translate(
                            offset: Offset(0, floatY),
                            child: Transform.scale(
                              scale: _medallionScale.value,
                              child: Opacity(
                                opacity: _medallionOpacity.value,
                                child: SizedBox(
                                  width: 172,
                                  height: 172,
                                  child: CustomPaint(
                                    painter: _OrbitalRingPainter(
                                      revealProgress: _logoSweep.value,
                                      rotationAngle: _loopController.value * 2 * math.pi,
                                      primary: primary,
                                      accent: goldAccent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Frosted Glassmorphic Pedestal Medallion
                          Transform.translate(
                            offset: Offset(0, floatY),
                            child: Transform.scale(
                              scale: _medallionScale.value,
                              child: Opacity(
                                opacity: _medallionOpacity.value,
                                child: Container(
                                  width: 146,
                                  height: 146,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.65),
                                        blurRadius: 36,
                                        offset: const Offset(0, 16),
                                      ),
                                      BoxShadow(
                                        color: primary.withValues(
                                          alpha: 0.22 + (0.06 * breath),
                                        ),
                                        blurRadius: 40,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 16,
                                        sigmaY: 16,
                                      ),
                                      child: CustomPaint(
                                        foregroundPainter: _SpecularRimPainter(
                                          primary: primary,
                                          goldAccent: goldAccent,
                                          shimmerProgress: _loopController.value,
                                        ),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              center: const Alignment(-0.3, -0.35),
                                              radius: 1.1,
                                              colors: [
                                                Colors.white.withValues(alpha: 0.09),
                                                const Color(0xFF181B28).withValues(alpha: 0.78),
                                                const Color(0xFF0D0F17).withValues(alpha: 0.92),
                                              ],
                                              stops: const [0.0, 0.55, 1.0],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Feathered Diagonal Sweep & Specular Shimmer on Fox Emblem
                          Transform.translate(
                            offset: Offset(0, floatY),
                            child: Transform.rotate(
                              angle: _logoTilt.value,
                              child: Transform.scale(
                                scale: _logoScale.value,
                                child: ShaderMask(
                                  // Soft feathered diagonal reveal mask
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (bounds) {
                                    final p = _logoSweep.value;
                                    final lead = (p * 1.35).clamp(0.0, 1.0);
                                    final trail = (lead - 0.32).clamp(0.0, 1.0);
                                    return LinearGradient(
                                      begin: Alignment.bottomLeft,
                                      end: Alignment.topRight,
                                      colors: const [
                                        Colors.white,
                                        Colors.white,
                                        Colors.transparent,
                                      ],
                                      stops: [0.0, trail, lead],
                                    ).createShader(bounds);
                                  },
                                  child: ShaderMask(
                                    // Specular metallic light sheen across the fox
                                    blendMode: BlendMode.srcATop,
                                    shaderCallback: (bounds) {
                                      final pos = _shimmerSweep.value;
                                      return LinearGradient(
                                        begin: const Alignment(-1.0, -0.6),
                                        end: const Alignment(1.0, 0.6),
                                        colors: [
                                          Colors.white.withValues(alpha: 0.0),
                                          goldAccent.withValues(alpha: 0.25),
                                          Colors.white.withValues(alpha: 0.55),
                                          goldAccent.withValues(alpha: 0.25),
                                          Colors.white.withValues(alpha: 0.0),
                                        ],
                                        stops: [
                                          (pos - 0.28).clamp(0.0, 1.0),
                                          (pos - 0.10).clamp(0.0, 1.0),
                                          pos.clamp(0.0, 1.0),
                                          (pos + 0.10).clamp(0.0, 1.0),
                                          (pos + 0.28).clamp(0.0, 1.0),
                                        ],
                                      ).createShader(bounds);
                                    },
                                    child: Image.asset(
                                      'assets/images/icon.png',
                                      width: 102,
                                      height: 102,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Staggered Character-by-Character Brand Title ("Z SPEED")
                    _buildStaggeredTitle(primary, goldAccent),

                    const SizedBox(height: 12),

                    // Precision Laser Horizon Streak with Glowing Core
                    Opacity(
                      opacity: _laserOpacity.value,
                      child: SizedBox(
                        width: 148 * _laserWidth.value,
                        height: 10,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 1.5,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: const LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    primary,
                                    goldAccent,
                                    primary,
                                    Colors.transparent,
                                  ],
                                  stops: [0.0, 0.25, 0.5, 0.75, 1.0],
                                ),
                              ),
                            ),
                            // Center bright flare node
                            Container(
                              width: 28 * _laserWidth.value,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: goldAccent,
                                boxShadow: [
                                  BoxShadow(
                                    color: primary.withValues(alpha: 0.85),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Luxury Frosted Glass Tagline Capsule
                    SlideTransition(
                      position: _pillSlide,
                      child: Opacity(
                        opacity: _pillOpacity.value,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            color: Colors.white.withValues(alpha: 0.04),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.09),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: secondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'FAST DELIVERY, DELIVERED',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Cairo',
                                  letterSpacing: 2.2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 5. Minimalist Luxury Bottom Shimmer Progress Track
              Positioned(
                bottom: MediaQuery.paddingOf(context).bottom + 42,
                child: Opacity(
                  opacity: _footerOpacity.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 136,
                        height: 2.5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: CustomPaint(
                            painter: _CometProgressPainter(
                              progress: _loopController.value,
                              primary: primary,
                              accent: goldAccent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Paints subtle concentric radar circles and faint architectural crosshairs
/// in the background for a flagship luxury depth effect.
class _LuxuryBackdropPainter extends CustomPainter {
  final double revealProgress;
  final double breath;
  final Color primaryColor;

  const _LuxuryBackdropPainter({
    required this.revealProgress,
    required this.breath,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 42);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 1; i <= 3; i++) {
      final radius = (115.0 * i) + (breath * 3.0 * i);
      final alpha = (0.12 - (i * 0.03)).clamp(0.01, 0.15) * revealProgress;
      ringPaint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LuxuryBackdropPainter oldDelegate) {
    return oldDelegate.revealProgress != revealProgress ||
        oldDelegate.breath != breath;
  }
}

/// Paints the dual precision orbital arcs and rotating comet tail around the emblem.
class _OrbitalRingPainter extends CustomPainter {
  final double revealProgress;
  final double rotationAngle;
  final Color primary;
  final Color accent;

  const _OrbitalRingPainter({
    required this.revealProgress,
    required this.rotationAngle,
    required this.primary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (revealProgress <= 0.01) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle static outer track
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.07 * revealProgress);
    canvas.drawCircle(center, radius, trackPaint);

    // Sweeping gradient orbital comet arc 1
    final sweepAngle = math.pi * 0.75 * revealProgress;
    final arcPaint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        colors: [
          Colors.transparent,
          primary.withValues(alpha: 0.65 * revealProgress),
          accent.withValues(alpha: 0.95 * revealProgress),
        ],
        stops: const [0.0, 0.65, 1.0],
        transform: GradientRotation(rotationAngle),
      ).createShader(rect);

    canvas.drawArc(
      rect,
      rotationAngle + (math.pi * 2 - sweepAngle),
      sweepAngle,
      false,
      arcPaint1,
    );

    // Counter-balanced secondary arc on opposite side
    final oppositeAngle = rotationAngle + math.pi;
    final arcPaint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        colors: [
          Colors.transparent,
          primary.withValues(alpha: 0.45 * revealProgress),
        ],
        stops: const [0.4, 1.0],
        transform: GradientRotation(oppositeAngle),
      ).createShader(rect);

    canvas.drawArc(
      rect,
      oppositeAngle + (math.pi * 2 - sweepAngle * 0.6),
      sweepAngle * 0.6,
      false,
      arcPaint2,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitalRingPainter oldDelegate) {
    return oldDelegate.revealProgress != revealProgress ||
        oldDelegate.rotationAngle != rotationAngle;
  }
}

/// Paints a metallic specular rim border around the frosted glass medallion.
class _SpecularRimPainter extends CustomPainter {
  final Color primary;
  final Color goldAccent;
  final double shimmerProgress;

  const _SpecularRimPainter({
    required this.primary,
    required this.goldAccent,
    required this.shimmerProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          goldAccent.withValues(alpha: 0.55),
          primary.withValues(alpha: 0.25),
          Colors.white.withValues(alpha: 0.05),
          primary.withValues(alpha: 0.30),
        ],
        stops: const [0.0, 0.35, 0.70, 1.0],
      ).createShader(rect);

    canvas.drawOval(rect.deflate(0.8), borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) {
    return oldDelegate.shimmerProgress != shimmerProgress;
  }
}

/// Paints a smooth, luminous comet bar inside the bottom minimalist loading track.
class _CometProgressPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color accent;

  const _CometProgressPainter({
    required this.progress,
    required this.primary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cometWidth = size.width * 0.48;
    final startX = (size.width + cometWidth) * progress - cometWidth;
    final rect = Rect.fromLTWH(startX, 0, cometWidth, size.height);

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          primary,
          accent,
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.80, 1.0],
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CometProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
