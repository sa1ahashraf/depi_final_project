import 'package:depi_final_project/features/authentication/authentication/presentation/screens/email_verification_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/forgot_password_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/login_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/pharmacy_pending_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/register_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:depi_final_project/core/widgets/splash/splash_screen.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/order_tracking_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/screens/pharmacy_details_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';
import 'package:depi_final_project/features/customer/profile/presentation/screens/customer_profile_screen.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    redirect: _authGuard,
    routes: [
      GoRoute(
        path: '/',
        name: AppRoutes.splashName,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        name: 'auth',
        redirect: (context, state) => AppRoutes.login,
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        name: 'verify-email',
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.pharmacyPending,
        name: 'pharmacy-pending',
        builder: (context, state) => const PharmacyPendingScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerHome,
        name: 'customer-home',
        builder: (context, state) => const PharmacySearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.pharmacyDiscovery,
        name: 'pharmacy-discovery',
        builder: (context, state) => const PharmacySearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.pharmacyDetails,
        name: 'pharmacy-details',
        builder: (context, state) {
          final pharmacyId =
              state.pathParameters['pharmacyId'] ?? 'pharmacy_al_nour';
          final query = state.uri.queryParameters['q'] ?? '';
          return PharmacyDetailsScreen(
            pharmacyId: pharmacyId,
            initialSearchQuery: query,
          );
        },
      ),
      GoRoute(
        path: '/pharmacy-details',
        name: 'pharmacy-details-direct',
        builder: (context, state) {
          final query = state.uri.queryParameters['q'] ?? '';
          return PharmacyDetailsScreen(
            pharmacyId: 'pharmacy_al_nour',
            initialSearchQuery: query,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.medicineSearch,
        name: 'medicine-search',
        builder: (context, state) => const PharmacySearchScreen(),
      ),
      _route(AppRoutes.medicineDetails, 'medicine-details', 'تفاصيل الدواء'),
      GoRoute(
        path: AppRoutes.cart,
        name: 'cart',
        builder: (context, state) => const CustomerCartScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerOrders,
        name: 'customer-orders',
        builder: (context, state) => const CustomerOrdersScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderTracking,
        name: 'order-tracking',
        builder: (context, state) {
          final orderId = state.pathParameters['orderId'] ?? '';
          return OrderTrackingScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: AppRoutes.customerProfile,
        name: 'customer-profile',
        builder: (context, state) => const CustomerProfileScreen(),
      ),
      _route(AppRoutes.pharmacyHome, 'pharmacy-home', 'لوحة الصيدلية'),
      _route(AppRoutes.inventory, 'inventory', 'المخزون'),
      _route(AppRoutes.inventoryItem, 'inventory-item', 'عنصر المخزون'),
      _route(AppRoutes.pharmacyOrders, 'pharmacy-orders', 'طلبات الصيدلية'),
      _route(AppRoutes.pharmacyProfile, 'pharmacy-profile', 'بيانات الصيدلية'),
    ],
    errorBuilder: (context, state) => _RoutePlaceholder(
      title: 'الصفحة غير موجودة',
      message: state.uri.toString(),
    ),
  );

  /// Screens that can be opened without a signed-in user.
  static bool _isPublic(String location) =>
      location == '/' || location.startsWith(AppRoutes.auth);

  /// Signed-out users are sent to the login screen for every private route.
  static String? _authGuard(BuildContext context, GoRouterState state) {
    if (_isPublic(state.matchedLocation)) return null;
    try {
      if (FirebaseAuth.instance.currentUser == null) return AppRoutes.login;
    } catch (_) {
      // Firebase isn't initialised (e.g. widget tests) → don't block.
    }
    return null;
  }

  static GoRoute _route(String path, String name, String title) {
    return GoRoute(
      path: path,
      name: name,
      builder: (context, state) => _RoutePlaceholder(title: title),
    );
  }
}

abstract final class AppRoutes {
  static const splashName = 'splash';
  static const auth = '/auth';
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const verifyEmail = '/auth/verify-email';
  static const forgotPassword = '/auth/forgot-password';
  static const pharmacyPending = '/auth/pharmacy-pending';
  static const customerHome = '/customer';
  static const pharmacyDiscovery = '/customer/pharmacies';
  static const pharmacyDetails = '/customer/pharmacies/:pharmacyId';
  static const medicineSearch = '/customer/medicines';
  static const medicineDetails = '/customer/medicines/:medicineId';
  static const cart = '/customer/cart';
  static const customerOrders = '/customer/orders';
  static const orderTracking = '/customer/orders/:orderId';
  static const customerProfile = '/customer/profile';
  static const pharmacyHome = '/pharmacy';
  static const inventory = '/pharmacy/inventory';
  static const inventoryItem = '/pharmacy/inventory/item/:itemId';
  static const pharmacyOrders = '/pharmacy/orders';
  static const pharmacyProfile = '/pharmacy/profile';
}

class _RoutePlaceholder extends StatelessWidget {
  const _RoutePlaceholder({required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(message ?? 'سيتم ربط هذه الشاشة بميزة الفريق المختصة.'),
      ),
    );
  }
}
