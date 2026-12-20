import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:z_speed/core/injection.dart';
import 'package:z_speed/core/utils/search_helper.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
import 'package:z_speed/features/customer/model/saved_address.dart';
import 'package:z_speed/features/customer/widgets/guest_auth_prompt.dart';
import 'package:z_speed/l10n/app_localizations.dart';
import 'package:z_speed/features/auth/model/user_model.dart';
import 'package:z_speed/features/home/widgets/home_service_grid.dart';
import 'package:z_speed/features/notification/cubit/notification_cubit.dart';
import 'package:z_speed/features/notification/cubit/notification_state.dart';
import 'package:z_speed/features/notification/view/notification_list_page.dart';
import 'package:z_speed/features/settings/view/settings_screen.dart';
import 'package:z_speed/features/customer/view/customer_app_screen.dart';
import 'package:z_speed/features/customer/view/history_hub_screen.dart';
import 'package:z_speed/features/cart/model/cart_item.dart';
import 'package:z_speed/features/cart/cubit/cart_cubit.dart';
import 'package:z_speed/features/home/widgets/home_discover_feed.dart';
import 'package:z_speed/features/stories/widgets/story_circle_list.dart';

class HomePage extends StatefulWidget {
  final AppUser? currentUser;
  final Function(VendorType)? onVendorTypeSelected;
  final Function(String query, VendorType detectedType)? onSearchSubmitted;

  const HomePage({
    super.key,
    this.currentUser,
    this.onVendorTypeSelected,
    this.onSearchSubmitted,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _entranceController;

  late final Animation<double> _headerAnimation;
  late final Animation<double> _greetingAnimation;
  late final Animation<double> _orderNowAnimation;
  late final Animation<double> _storiesAnimation;
  late final Animation<double> _servicesAnimation;
  late final Animation<double> _feedAnimation;

  bool _isSearchFocused = false;
  String? _cachedPrefAddress;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChange);
    _loadCachedAddress();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    const entranceCurve = Cubic(0.16, 1.0, 0.3, 1.0);

    _headerAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.45, curve: entranceCurve),
    );
    _greetingAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.10, 0.55, curve: entranceCurve),
    );
    _orderNowAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.20, 0.65, curve: entranceCurve),
    );
    _storiesAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.30, 0.75, curve: entranceCurve),
    );
    _servicesAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.40, 0.85, curve: entranceCurve),
    );
    _feedAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.50, 1.0, curve: entranceCurve),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _entranceController.forward();
      }
    });
  }

  Future<void> _loadCachedAddress() async {
    final prefs = getIt<SharedPreferences>();
    final addr = prefs.getString('initial_user_address');
    if (addr != null && addr.isNotEmpty && mounted) {
      setState(() {
        _cachedPrefAddress = addr;
      });
    }
  }

  void _onSearchFocusChange() {
    setState(() {
      _isSearchFocused = _searchFocusNode.hasFocus;
    });
  }

  /// Service categories displayed on the home page.
  List<ServiceCategory> get _services {
    final l10n = AppLocalizations.of(context)!;

    // Display names from localization
    final meatProteins = l10n.meatAndProteins;
    final clothes = l10n.clothes;
    final buySell = l10n.buyAndSell;
    final electronics = l10n.electronics;

    return [
      ServiceCategory(
        name: l10n.food,
        title: l10n.gourmetDining,
        tag: l10n.food,
        image: 'assets/images/home/gourmet_dining.jpg',
        icon: Icons.restaurant_rounded,
        color: const Color(0xFFF35535),
        isActive: true,
      ),
      ServiceCategory(
        name: l10n.groceries,
        title: l10n.market,
        tag: l10n.groceries,
        image: 'assets/images/home/freshMarket.jpg',
        icon: Icons.local_grocery_store_rounded,
        color: const Color(0xFF4CAF50),
        isActive: true,
      ),
      ServiceCategory(
        name: l10n.transport,
        title: l10n.cityTravel,
        tag: l10n.transport,
        image: 'assets/images/home/transport.jpg',
        icon: Icons.local_taxi_rounded,
        color: const Color(0xFF2196F3),
        isActive: true,
      ),
      ServiceCategory(
        name: l10n.pharmacy,
        title: l10n.wellnessCheck,
        tag: l10n.pharmacy,
        image: 'assets/images/home/pharmacy.jpg',
        icon: Icons.local_pharmacy_rounded,
        color: const Color(0xFFE91E63),
        isActive: true,
      ),
      ServiceCategory(
        name: l10n.localeName == 'ar' ? 'المكتبات' : 'Bookstores',
        title: l10n.curatedReads,
        tag: l10n.localeName == 'ar' ? 'المكتبات' : 'Bookstores',
        image: 'assets/images/home/bookstores.jpg',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFF8B5CF6),
        isActive: true,
      ),
      ServiceCategory(
        name: l10n.localeName == 'ar' ? 'الأثاث' : 'Furniture',
        title: l10n.cozySpaces,
        tag: l10n.localeName == 'ar' ? 'الأثاث' : 'Furniture',
        image: 'assets/images/home/furniture.jpg',
        icon: Icons.chair_rounded,
        color: const Color(0xFFF59E0B),
        isActive: true,
      ),

      // ── New categories ──
      ServiceCategory(
        name: meatProteins,
        title: meatProteins,
        tag: meatProteins,
        image: 'assets/images/home/meats.jpg',
        icon: Icons.restaurant_menu_rounded,
        color: const Color(0xFFEF4444),
        isActive: true,
      ),
      ServiceCategory(
        name: clothes,
        title: clothes,
        tag: clothes,
        image: 'assets/images/home/clothes.jpg',
        icon: Icons.checkroom_rounded,
        color: const Color(0xFFEC4899),
        isActive: true,
      ),
      ServiceCategory(
        name: buySell,
        title: buySell,
        tag: buySell,
        image: 'assets/images/home/sellbuy.jpg',
        icon: Icons.swap_horiz_rounded,
        color: const Color(0xFF8B5CF6),
        isActive: true,
      ),
      ServiceCategory(
        name: electronics,
        title: electronics,
        tag: electronics,
        image: 'assets/images/home/electronics.jpg',
        icon: Icons.devices_rounded,
        color: const Color(0xFF3B82F6),
        isActive: true,
      ),
    ];
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  void _navigateToVendor(VendorType vendorType) {
    if (widget.onVendorTypeSelected != null) {
      widget.onVendorTypeSelected!(vendorType);
      return;
    }
    final notificationCubit = context.read<NotificationCubit>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider<NotificationCubit>.value(
          value: notificationCubit,
          child: CustomerApp(vendorType: vendorType),
        ),
      ),
    );
  }

  void _handleServiceTap(ServiceCategory service) {
    final l10n = AppLocalizations.of(context)!;

    // ignore: avoid_print
    print(
      '[TAP] service.name="${service.name}" food="${l10n.food}" groceries="${l10n.groceries}" pharmacy="${l10n.pharmacy}"',
    );

    if (service.name == l10n.food) {
      // ignore: avoid_print
      print('[TAP] → VendorType.restaurant');
      _navigateToVendor(VendorType.restaurant);
    } else if (service.name == l10n.groceries) {
      // ignore: avoid_print
      print('[TAP] → VendorType.supermarket');
      _navigateToVendor(VendorType.supermarket);
    } else if (service.name == l10n.pharmacy) {
      // ignore: avoid_print
      print('[TAP] → VendorType.pharmacy');
      _navigateToVendor(VendorType.pharmacy);
    } else if (service.name ==
        (l10n.localeName == 'ar' ? 'المكتبات' : 'Bookstores')) {
      // ignore: avoid_print
      print('[TAP] → VendorType.bookstore');
      _navigateToVendor(VendorType.bookstore);
    } else if (service.name ==
        (l10n.localeName == 'ar' ? 'الأثاث' : 'Furniture')) {
      // ignore: avoid_print
      print('[TAP] → VendorType.homeFurnishing');
      _navigateToVendor(VendorType.homeFurnishing);
    } else if (service.name == l10n.transport) {
      // ignore: avoid_print
      print('[TAP] → TransportBookingScreen');
      Navigator.of(context, rootNavigator: true).pushNamed('/transport/book');
    } else if (service.name == l10n.meatAndProteins) {
      _navigateToVendor(VendorType.meatAndProteins);
    } else if (service.name == l10n.clothes) {
      _navigateToVendor(VendorType.clothes);
    } else if (service.name == l10n.buyAndSell) {
      _navigateToVendor(VendorType.buyAndSell);
    } else if (service.name == l10n.electronics) {
      _navigateToVendor(VendorType.electronics);
    }
  }

  void _handleSearch(String query) {
    final notificationCubit = context.read<NotificationCubit>();
    final q = SearchHelper.normalize(query);
    var detectedType = VendorType.restaurant;

    if (q.contains('دوا') ||
        q.contains('ادوي') ||
        q.contains('علاج') ||
        q.contains('صيدل') ||
        q.contains('pharmacy') ||
        q.contains('medicine') ||
        q.contains('روشت') ||
        q.contains('دكتور')) {
      detectedType = VendorType.pharmacy;
    } else if (q.contains('سوبر') ||
        q.contains('ماركت') ||
        q.contains('grocery') ||
        q.contains('supermarket') ||
        q.contains('تسوق') ||
        q.contains('جبن') ||
        q.contains('حليب') ||
        q.contains('بقاله') ||
        q.contains('خضار') ||
        q.contains('فواكه') ||
        q.contains('مشروبات') ||
        q.contains('عصير') ||
        q.contains('شيبس')) {
      detectedType = VendorType.supermarket;
    } else if (q.contains('لحم') ||
        q.contains('لحوم') ||
        q.contains('دجاج') ||
        q.contains('فراخ') ||
        q.contains('سمك') ||
        q.contains('اسماك') ||
        q.contains('meat') ||
        q.contains('chicken') ||
        q.contains('fish') ||
        q.contains('protein')) {
      detectedType = VendorType.meatAndProteins;
    } else if (q.contains('ملابس') ||
        q.contains('ازياء') ||
        q.contains('فستان') ||
        q.contains('قميص') ||
        q.contains('عبايه') ||
        q.contains('موضه') ||
        q.contains('clothes') ||
        q.contains('fashion')) {
      detectedType = VendorType.clothes;
    } else if (q.contains('الكترونيات') ||
        q.contains('جوال') ||
        q.contains('هاتف') ||
        q.contains('موبايل') ||
        q.contains('لابتوب') ||
        q.contains('كمبيوتر') ||
        q.contains('تلفزيون') ||
        q.contains('electronics') ||
        q.contains('phone') ||
        q.contains('mobile') ||
        q.contains('laptop')) {
      detectedType = VendorType.electronics;
    } else if (q.contains('كتاب') ||
        q.contains('كتب') ||
        q.contains('مكتبه') ||
        q.contains('قلم') ||
        q.contains('book') ||
        q.contains('stationery')) {
      detectedType = VendorType.bookstore;
    } else if (q.contains('اثاث') ||
        q.contains('مفروشات') ||
        q.contains('سرير') ||
        q.contains('كرسي') ||
        q.contains('furniture') ||
        q.contains('chair')) {
      detectedType = VendorType.homeFurnishing;
    } else if (q.contains('مستعمل') ||
        q.contains('حراج') ||
        q.contains('بيع') ||
        q.contains('شراء') ||
        q.contains('used') ||
        q.contains('sell')) {
      detectedType = VendorType.buyAndSell;
    }

    if (widget.onSearchSubmitted != null) {
      widget.onSearchSubmitted!(query, detectedType);
      _searchController.clear();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider<NotificationCubit>.value(
          value: notificationCubit,
          child: CustomerApp(vendorType: detectedType, initialQuery: query),
        ),
      ),
    );
    _searchController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            Brightness.light, // Light icons on dark salmon background image
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: Stack(
            children: [
              // ── Background Image with Parallax, Overscroll Zoom & Dynamic Blur ──
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 380,
                child: AnimatedBuilder(
                  animation: _scrollController,
                  builder: (context, _) {
                    final double scrollOffset =
                        _scrollController.hasClients ? _scrollController.offset : 0.0;
                    // Parallax: shifts upwards slower than scroll content for multi-layer depth
                    final double parallaxOffset =
                        scrollOffset > 0 ? -scrollOffset * 0.42 : 0.0;
                    // Overscroll Stretch Zoom: when pulling down (iOS/Android bounce), scales up smoothly
                    final double overscrollScale = scrollOffset < 0
                        ? 1.0 + (-scrollOffset / 300.0).clamp(0.0, 0.45)
                        : 1.0;
                    // Dynamic blur increases subtly as user scrolls under content
                    final double dynamicBlur =
                        3.0 + (scrollOffset > 0 ? (scrollOffset / 75.0).clamp(0.0, 5.0) : 0.0);

                    return Transform.translate(
                      offset: Offset(0, parallaxOffset),
                      child: Transform.scale(
                        scale: overscrollScale,
                        alignment: Alignment.topCenter,
                        child: Container(
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage('assets/images/home/hero.jpg'),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: ClipRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: dynamicBlur,
                                sigmaY: dynamicBlur,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(
                                        alpha: 0.35 +
                                            (scrollOffset > 0
                                                ? (scrollOffset / 400.0).clamp(0.0, 0.25)
                                                : 0.0),
                                      ),
                                      Colors.black.withValues(alpha: 0.15),
                                      Theme.of(context).scaffoldBackgroundColor,
                                    ],
                                    stops: const [0.0, 0.6, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // ── Scrollable Content with Choreographed Entrance Animations ──
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Top Header Row (Location + Collapsed Search + Actions) ──
                      FadeTransition(
                        opacity: _headerAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, -0.2),
                            end: Offset.zero,
                          ).animate(_headerAnimation),
                          child: _buildTopHeaderRow(context),
                        ),
                      ),

                      // ── Greeting & Headline Section ──
                      FadeTransition(
                        opacity: _greetingAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.15),
                            end: Offset.zero,
                          ).animate(_greetingAnimation),
                          child: _buildGreetingSection(context),
                        ),
                      ),

                      // ── Order Now Button Section (Premium Shimmer, Glow & Tactile Scale) ──
                      FadeTransition(
                        opacity: _orderNowAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.2),
                            end: Offset.zero,
                          ).animate(_orderNowAnimation),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            child: _PremiumOrderNowButton(
                              onTap: () =>
                                  _navigateToVendor(VendorType.restaurant),
                            ),
                          ),
                        ),
                      ),

                      // ── Stories Section ──
                      FadeTransition(
                        opacity: _storiesAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.12),
                            end: Offset.zero,
                          ).animate(_storiesAnimation),
                          child: const StoryCircleList(),
                        ),
                      ),

                      // ── Services Section ──
                      FadeTransition(
                        opacity: _servicesAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.1),
                            end: Offset.zero,
                          ).animate(_servicesAnimation),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: HomeServiceGrid(
                              services: _services,
                              onServiceTap: _handleServiceTap,
                            ),
                          ),
                        ),
                      ),

                      // ── Discover Feed & Promo Section ──
                      FadeTransition(
                        opacity: _feedAnimation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.08),
                            end: Offset.zero,
                          ).animate(_feedAnimation),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                child: HomeDiscoverFeed(
                          onSeeAllStores: () =>
                              _navigateToVendor(VendorType.restaurant),
                          onSeeAllProducts: () =>
                              _navigateToVendor(VendorType.restaurant),
                          onQuickOrder:
                              (
                                name,
                                price,
                                image,
                                restaurantId,
                                menuItemId,
                                isOpen,
                                isBusy,
                              ) {
                                final authState = context
                                    .read<AuthCubit>()
                                    .state;
                                if (authState.isGuest) {
                                  GuestAuthPrompt.show(
                                    context,
                                    actionLabel: AppLocalizations.of(
                                      context,
                                    )!.addToCart,
                                  );
                                  return;
                                }

                                final isArabic =
                                    Localizations.localeOf(
                                      context,
                                    ).languageCode ==
                                    'ar';

                                if (!isOpen) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).hideCurrentSnackBar();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(
                                            Icons.storefront_rounded,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              isArabic
                                                  ? 'هذا المتجر مغلق حالياً ولا يمكن استقبال طلبات'
                                                  : 'This store is currently closed and not accepting orders',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: Colors.red.shade700,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                if (isBusy) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).hideCurrentSnackBar();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(
                                            Icons.access_time_filled_rounded,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.vendorCurrentlyBusy,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: Colors.amber.shade900,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final cartCubit = context.read<CartCubit>();
                                final cartItem = CartItem(
                                  id: DateTime.now().millisecondsSinceEpoch
                                      .toString(),
                                  menuItemId: menuItemId,
                                  restaurantId: restaurantId,
                                  menuItemName: name,
                                  unitPrice: price,
                                  quantity: 1.0,
                                  itemTotal: price,
                                  addedAt: DateTime.now(),
                                  imageUrl: image,
                                );

                                if (cartCubit.state.hasRestaurantConflict(
                                  restaurantId,
                                )) {
                                  _showReplaceCartDialog(cartCubit, cartItem);
                                  return;
                                }

                                cartCubit.addToCart(cartItem);
                                ScaffoldMessenger.of(
                                  context,
                                ).hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isArabic
                                                ? 'تمت إضافة $name إلى السلة بنجاح! 🛒'
                                                : 'Added $name to cart successfully! 🛒',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: const Color(0xFFF35535),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                );
                              },
                        ),
                              ),

                              // ── Promo / Info Banner Section ──
                              Container(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 24,
                                ),
                                child: _buildPromoBanner(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 110),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF381C18), Color(0xFF22110F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFF35535).withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: const Text(
                    'PROMO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF35535),
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context)!.fastDelivery,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  AppLocalizations.of(context)!.orderFoodBestRestaurants,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.5),
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                _TactileButton(
                  onTap: () => _navigateToVendor(VendorType.restaurant),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6243), Color(0xFFF35535)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF35535).withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.browseRestaurantsBtn,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          _FloatingWidget(
            child: Image.asset(
              'assets/images/icon.png',
              width: 100,
              height: 100,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Image.asset(
                'assets/images/z_speed_icon.png',
                width: 100,
                height: 100,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.restaurant_rounded,
                  size: 60,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassButton({
    required Widget child,
    required VoidCallback onTap,
    double radius = 21,
    double width = 42,
    double height = 42,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            borderRadius: BorderRadius.circular(radius),
            splashColor: const Color(0xFFF35535).withValues(alpha: 0.25),
            highlightColor: Colors.white.withValues(alpha: 0.1),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeaderRow(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    final double safeAreaLeft = MediaQuery.of(context).padding.left;
    final double safeAreaRight = MediaQuery.of(context).padding.right;

    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final user = context.watch<AuthCubit>().state.user;
    final currentAddress = (user?.savedAddresses.isNotEmpty ?? false)
        ? user!.savedAddresses.first.address
        : (_cachedPrefAddress ?? '');

    final displayCity = currentAddress.isNotEmpty
        ? _formatCityOrShort(currentAddress)
        : (isAr ? 'القاهرة' : 'Cairo');

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(
        16 + safeAreaLeft,
        statusBarHeight + 8,
        16 + safeAreaRight,
        6,
      ),
      child: SizedBox(
        height: 44,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double totalWidth = constraints.maxWidth;
            // Action buttons on the trailing end: Menu (42) + 6 + Notifs (42) + 6 + History (42) = 138
            const double trailingActionsWidth = 138.0;
            const double searchButtonWidth = 42.0;
            const double gap = 6.0;

            // In collapsed state: search button sits right before the 3 trailing action buttons
            const double collapsedSearchEnd = trailingActionsWidth + gap; // 144.0
            final double collapsedSearchStart =
                totalWidth - collapsedSearchEnd - searchButtonWidth;

            // In expanded state: search bar expands left/start to 0.0 and right/end leaving 50px for close button
            const double expandedSearchStart = 0.0;
            const double expandedSearchEnd = 50.0;

            final double currentSearchStart = _isSearchFocused
                ? expandedSearchStart
                : collapsedSearchStart;
            final double currentSearchEnd = _isSearchFocused
                ? expandedSearchEnd
                : collapsedSearchEnd;

            // Location capsule width spans from start to search button minus 8px gap
            final double locationCapsuleWidth = collapsedSearchStart > 8.0
                ? (collapsedSearchStart - 8.0)
                : 100.0;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // ── 1. Delivery Location Capsule (Animates out to start/left) ──
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: 0,
                  width: locationCapsuleWidth,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    opacity: _isSearchFocused ? 0.0 : 1.0,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      offset: _isSearchFocused
                          ? const Offset(-0.18, 0)
                          : Offset.zero,
                      child: IgnorePointer(
                        ignoring: _isSearchFocused,
                        child: _buildDeliveryLocationCapsule(
                          context,
                          isAr,
                          displayCity,
                        ),
                      ),
                    ),
                  ),
                ),

                // ── 2. Trailing Action Buttons (Animates out to end/right) ──
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  width: trailingActionsWidth,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    opacity: _isSearchFocused ? 0.0 : 1.0,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      offset: _isSearchFocused
                          ? const Offset(0.18, 0)
                          : Offset.zero,
                      child: IgnorePointer(
                        ignoring: _isSearchFocused,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            // History Button
                            _buildGlassButton(
                              width: 42,
                              height: 42,
                              radius: 21,
                              onTap: () {
                                final authState =
                                    context.read<AuthCubit>().state;
                                if (authState.isGuest) {
                                  GuestAuthPrompt.show(
                                    context,
                                    actionLabel: AppLocalizations.of(
                                      context,
                                    )!.viewOrders,
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const HistoryHubScreen(),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.history_rounded,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),

                            const SizedBox(width: 6),

                            // Notifications Button with Pulsing Badge
                            _buildNotificationButton(context),

                            const SizedBox(width: 6),

                            // Menu Button
                            _buildMenuButton(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ── 3. Close Button (Scales/fades in at end/right when Search is Focused) ──
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  width: 42,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeInOut,
                    opacity: _isSearchFocused ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      scale: _isSearchFocused ? 1.0 : 0.5,
                      child: IgnorePointer(
                        ignoring: !_isSearchFocused,
                        child: _buildGlassButton(
                          width: 42,
                          height: 42,
                          radius: 21,
                          onTap: () {
                            _searchFocusNode.unfocus();
                            _searchController.clear();
                            setState(() {
                              _isSearchFocused = false;
                            });
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // ── 4. The Morphing Search Bar (Animates Start AND End simultaneously!) ──
                AnimatedPositionedDirectional(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  top: 0,
                  bottom: 0,
                  start: currentSearchStart,
                  end: currentSearchEnd,
                  child: _buildAnimatedExpandingSearchBar(context, isAr),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDeliveryLocationCapsule(
    BuildContext context,
    bool isAr,
    String displayCity,
  ) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              _handleLocationPicker(context);
            },
            borderRadius: BorderRadius.circular(22),
            splashColor: const Color(0xFFF35535).withValues(alpha: 0.25),
            highlightColor: Colors.white.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF35535).withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFF35535).withValues(alpha: 0.45),
                        width: 1,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 15,
                        color: Color(0xFFF35535),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isAr ? 'التوصيل إلى' : 'Deliver to',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.7),
                                letterSpacing: 0.1,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              isAr
                                  ? Icons.subdirectory_arrow_left_rounded
                                  : Icons.subdirectory_arrow_right_rounded,
                              size: 11,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                        Text(
                          displayCity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedExpandingSearchBar(BuildContext context, bool isAr) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.black.withValues(
          alpha: _isSearchFocused ? 0.38 : 0.28,
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: _isSearchFocused
              ? const Color(0xFFF35535)
              : Colors.white.withValues(alpha: 0.22),
          width: _isSearchFocused ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: _isSearchFocused
                ? const Color(0xFFF35535).withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: 0.12),
            blurRadius: _isSearchFocused ? 18 : 10,
            spreadRadius: _isSearchFocused ? 1 : 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: _isSearchFocused
              ? _buildSearchTextField(context, isAr)
              : InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _isSearchFocused = true;
                    });
                    _searchFocusNode.requestFocus();
                  },
                  borderRadius: BorderRadius.circular(21),
                  splashColor: const Color(0xFFF35535).withValues(alpha: 0.25),
                  highlightColor: Colors.white.withValues(alpha: 0.1),
                  child: const Center(
                    child: Icon(
                      Icons.search_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSearchTextField(BuildContext context, bool isAr) {
    return Center(
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        textAlign: TextAlign.start,
        textAlignVertical: TextAlignVertical.center,
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        textInputAction: TextInputAction.search,
        onSubmitted: (query) {
          if (query.trim().isNotEmpty) {
            _handleSearch(query.trim());
          }
        },
        decoration: InputDecoration(
          isDense: true,
          hintText: isAr
              ? 'ابحث عن وجبة، مطعم، بقالة...'
              : 'Search meals, restaurants, groceries...',
          hintStyle: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          border: InputBorder.none,
          prefixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 44,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFF35535),
            size: 20,
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 44,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 4,
          ),
        ),
        onChanged: (text) {
          setState(() {});
        },
      ),
    );
  }

  Widget _buildNotificationButton(BuildContext context) {
    return BlocBuilder<NotificationCubit, NotificationState>(
      builder: (context, state) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            _buildGlassButton(
              width: 42,
              height: 42,
              radius: 21,
              onTap: () {
                final authState = context.read<AuthCubit>().state;
                if (authState.isGuest) {
                  GuestAuthPrompt.show(
                    context,
                    actionLabel: 'notifications',
                  );
                  return;
                }
                final cubit = context.read<NotificationCubit>();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BlocProvider<NotificationCubit>.value(
                      value: cubit,
                      child: const NotificationListPage(),
                    ),
                  ),
                );
              },
              child: const Icon(
                Icons.notifications_outlined,
                color: Colors.white,
                size: 21,
              ),
            ),
            if (state.unreadCount > 0)
              Positioned(
                right: -1,
                top: -1,
                child: AnimatedScale(
                  scale: 1.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.elasticOut,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF5252), Color(0xFFF35535)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF35535).withValues(alpha: 0.55),
                          blurRadius: 8,
                          spreadRadius: 1,
                          offset: const Offset(0, 1),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white,
                        width: 1.2,
                      ),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    child: Center(
                      child: Text(
                        state.unreadCount > 99 ? '99+' : '${state.unreadCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMenuButton(BuildContext context) {
    return _buildGlassButton(
      width: 42,
      height: 42,
      radius: 21,
      onTap: () {
        final authState = context.read<AuthCubit>().state;
        if (authState.isGuest) {
          GuestAuthPrompt.show(
            context,
            actionLabel: AppLocalizations.of(context)!.viewProfile,
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SettingsPage()),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 15,
            height: 2.2,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 3.5),
          Container(
            width: 20,
            height: 2.2,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 3.5),
          Container(
            width: 13,
            height: 2.2,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLocationPicker(BuildContext context) async {
    final navigator = Navigator.of(context);
    final authCubit = context.read<AuthCubit>();
    final user = authCubit.state.user;
    final savedAddresses = user?.savedAddresses ?? const [];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pickedAction = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        final isAr = Localizations.localeOf(sheetCtx).languageCode == 'ar';
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF181B26) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFFF35535),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAr
                            ? 'اختر عنوان التوصيل'
                            : 'Select Delivery Location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(
                      0xFFF35535,
                    ).withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.map_rounded,
                      color: Color(0xFFF35535),
                    ),
                  ),
                  title: Text(
                    isAr
                        ? 'اختر موقعاً جديداً على الخريطة'
                        : 'Choose New Location on Map',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'استعراض خريطة نطاق التوصيل وتحديد نقطة'
                        : 'Browse delivery coverage and set pin',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  ),
                  onTap: () => Navigator.pop(sheetCtx, 'map'),
                ),
                if (savedAddresses.isNotEmpty) ...[
                  Divider(height: 1, color: theme.dividerColor),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Text(
                      isAr ? 'العناوين المحفوظة' : 'Saved Addresses',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                      ),
                    ),
                  ),
                  ...savedAddresses.map(
                    (addr) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isDark ? const Color(0xFF222636) : Colors.grey.shade100,
                        child: Icon(
                          addr.type == 'office' ||
                                  addr.label.toUpperCase() == 'WORK'
                              ? Icons.work_outline_rounded
                              : addr.type == 'villa'
                              ? Icons.villa_outlined
                              : Icons.home_outlined,
                          color: const Color(0xFFF35535),
                        ),
                      ),
                      title: Text(
                        addr.label,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        addr.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                        ),
                      ),
                      onTap: () => Navigator.pop(sheetCtx, addr.id),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      },
    );

    if (pickedAction == null || !mounted) return;

    if (pickedAction == 'map') {
      final result = await navigator.push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (_) => const MapLocationPicker(enforceDeliveryZone: true),
        ),
      );

      if (result != null && mounted) {
        final lat = (result['lat'] as num?)?.toDouble() ?? 0.0;
        final lng = (result['lng'] as num?)?.toDouble() ?? 0.0;
        final address = (result['address'] as String?) ?? '';

        final prefs = getIt<SharedPreferences>();
        await prefs.setDouble('initial_user_lat', lat);
        await prefs.setDouble('initial_user_lng', lng);
        await prefs.setString('initial_user_address', address);

        setState(() {
          _cachedPrefAddress = address;
        });

        if (user != null && user.type == UserType.customer) {
          await authCubit.addSavedAddress(
            SavedAddress(
              id: 'addr_${DateTime.now().millisecondsSinceEpoch}',
              label: 'Selected Location',
              address: address,
              latitude: lat,
              longitude: lng,
            ),
          );
        }
      }
    } else {
      // Picked an existing saved address
      final selectedAddr = savedAddresses.firstWhere(
        (a) => a.id == pickedAction,
        orElse: () => savedAddresses.first,
      );
      final prefs = getIt<SharedPreferences>();
      await prefs.setDouble('initial_user_lat', selectedAddr.latitude);
      await prefs.setDouble('initial_user_lng', selectedAddr.longitude);
      await prefs.setString('initial_user_address', selectedAddr.address);

      setState(() {
        _cachedPrefAddress = selectedAddr.address;
      });
    }
  }

  String _formatCityOrShort(String fullAddress) {
    if (fullAddress.isEmpty) return 'Cairo';
    final parts = fullAddress
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return fullAddress;
    // If first part is a street/building number like "72", use the city/district name if present
    if (RegExp(r'^\d+$').hasMatch(parts.first) && parts.length > 1) {
      return parts[1];
    }
    return parts.first;
  }

  Widget _buildGreetingSection(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final user = context.watch<AuthCubit>().state.user;
    final firstName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim().split(' ').first
        : null;

    final hour = DateTime.now().hour;
    final isEvening = hour >= 16 || hour < 4;
    final greetingBase = isAr
        ? (isEvening ? 'مساء الخير' : 'صباح الخير')
        : (isEvening ? 'Good evening' : 'Good morning');

    final greetingText = firstName != null
        ? '$greetingBase، $firstName'
        : greetingBase;

    final question = isAr
        ? 'ماذا تريد ان تأكل اليوم؟'
        : 'What would you like to eat today?';

    final double safeAreaLeft = MediaQuery.of(context).padding.left;
    final double safeAreaRight = MediaQuery.of(context).padding.right;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18 + safeAreaLeft,
        12,
        18 + safeAreaRight,
        2,
      ),
      child: Column(
        crossAxisAlignment:
            isAr ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                greetingText,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  shadows: [
                    Shadow(
                      color: Colors.black45,
                      offset: Offset(0, 2),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _WavingHand(),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            question,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.92),
              letterSpacing: -0.3,
              shadows: const [
                Shadow(
                  color: Colors.black45,
                  offset: Offset(0, 2),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Show dialog to replace cart with items from a different restaurant.
  void _showReplaceCartDialog(CartCubit cartCubit, CartItem newItem) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark
              ? const BorderSide(color: Color(0xFF2A2F40))
              : BorderSide.none,
        ),
        title: Text(
          AppLocalizations.of(context)!.replaceCartItems,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          AppLocalizations.of(context)!.replaceCartContent,
          style: TextStyle(
            color: isDark ? const Color(0xFF94A3B8) : Colors.black54,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context)!.cancel,
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              cartCubit.replaceCartWithItem(newItem);
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    AppLocalizations.of(
                      context,
                    )!.addedToCartItem(newItem.menuItemName),
                  ),
                  backgroundColor: const Color(0xFFF35535),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35535),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              AppLocalizations.of(context)!.replace,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Supporting Premium Animation Widgets for Home Screen ──

class _WavingHand extends StatefulWidget {
  const _WavingHand();

  @override
  State<_WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<_WavingHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _waveAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 0.28).chain(CurveTween(curve: Curves.easeOut)),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.28, end: -0.22).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -0.22, end: 0.18).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.18, end: -0.12).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -0.12, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 25,
      ),
    ]).animate(_controller);

    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _waveAnimation,
      builder: (context, _) {
        return Transform.rotate(
          angle: _waveAnimation.value,
          origin: const Offset(10, 14),
          child: const Text('👋', style: TextStyle(fontSize: 22)),
        );
      },
    );
  }
}

class _PremiumOrderNowButton extends StatefulWidget {
  final VoidCallback onTap;

  const _PremiumOrderNowButton({required this.onTap});

  @override
  State<_PremiumOrderNowButton> createState() => _PremiumOrderNowButtonState();
}

class _PremiumOrderNowButtonState extends State<_PremiumOrderNowButton>
    with TickerProviderStateMixin {
  late final AnimationController _glowController;
  late final AnimationController _shimmerController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _glowController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AnimatedBuilder(
      animation: Listenable.merge([_glowController, _shimmerController]),
      builder: (context, _) {
        final glowProgress = CurvedAnimation(
          parent: _glowController,
          curve: Curves.easeInOutSine,
        ).value;
        final shimmerProgress = _shimmerController.value;

        final glowBlur = 12.0 + (10.0 * glowProgress);
        final glowSpread = 0.5 + (1.5 * glowProgress);
        final glowAlpha = 0.16 + (0.20 * glowProgress);

        return GestureDetector(
          onTapDown: (_) {
            HapticFeedback.lightImpact();
            setState(() => _isPressed = true);
          },
          onTapUp: (_) {
            setState(() => _isPressed = false);
            widget.onTap();
          },
          onTapCancel: () {
            setState(() => _isPressed = false);
          },
          child: AnimatedScale(
            scale: _isPressed ? 0.965 : 1.0,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF35535).withValues(alpha: glowAlpha),
                    blurRadius: glowBlur,
                    spreadRadius: glowSpread,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.4,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Stack(
                    children: [
                      // Diagonal light reflection sheen beam
                      Positioned.fill(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            final travelDistance = width + 140;
                            final currentLeft = (shimmerProgress * travelDistance) - 70;
                            return Stack(
                              children: [
                                Positioned(
                                  left: currentLeft,
                                  top: -20,
                                  bottom: -20,
                                  width: 55,
                                  child: Transform.rotate(
                                    angle: 0.35,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.white.withValues(alpha: 0.0),
                                            Colors.white.withValues(alpha: 0.24),
                                            Colors.white.withValues(alpha: 0.0),
                                          ],
                                          stops: const [0.0, 0.5, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      // Content
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF35535).withValues(alpha: 0.25),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shopping_bag_outlined,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              AppLocalizations.of(context)!.orderNow,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Transform.translate(
                              offset: Offset(
                                isAr ? -2.0 * glowProgress : 2.0 * glowProgress,
                                0,
                              ),
                              child: Icon(
                                isAr
                                    ? Icons.arrow_back_rounded
                                    : Icons.arrow_forward_rounded,
                                color: Colors.white.withValues(alpha: 0.8),
                                size: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FloatingWidget extends StatefulWidget {
  final Widget child;

  const _FloatingWidget({required this.child});

  @override
  State<_FloatingWidget> createState() => _FloatingWidgetState();
}

class _FloatingWidgetState extends State<_FloatingWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final offset = CurvedAnimation(
          parent: _controller,
          curve: Curves.easeInOutSine,
        ).value * 6.0;
        return Transform.translate(
          offset: Offset(0, -offset + 3.0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _TactileButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final BorderRadius? borderRadius;

  const _TactileButton({
    required this.child,
    required this.onTap,
    this.borderRadius,
  });

  @override
  State<_TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<_TactileButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _isPressed = true);
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
