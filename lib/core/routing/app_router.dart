import 'package:depi_final_project/features/authentication/authentication/presentation/screens/email_verification_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/forgot_password_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/login_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/pharmacy_pending_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/screens/register_screen.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/widgets/navigation/role_navigation_shell.dart';
import 'package:depi_final_project/features/chat/presentation/screens/chat_details_screen.dart';
import 'package:depi_final_project/features/chat/presentation/screens/conversations_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:depi_final_project/core/widgets/splash/splash_screen.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/order_tracking_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/screens/pharmacy_details_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';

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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RoleNavigationShell(
          role: UserRole.customer,
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.customerProfile,
                name: 'customer-profile',
                builder: (context, state) => _RoutePlaceholder(title: 'حسابي'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.customerHome,
                name: 'customer-home',
                builder: (context, state) =>
                    _RoutePlaceholder(title: 'الرئيسية'),
                routes: [
                  GoRoute(
                    path: 'pharmacies',
                    name: 'pharmacy-discovery',
                    builder: (context, state) => const PharmacySearchScreen(),
                  ),
                  GoRoute(
                    path: 'pharmacies/:pharmacyId',
                    name: 'pharmacy-details',
                    builder: (context, state) {
                      final pharmacyId =
                          state.pathParameters['pharmacyId'] ??
                          'pharmacy_al_nour';
                      final query = state.uri.queryParameters['q'] ?? '';
                      return PharmacyDetailsScreen(
                        pharmacyId: pharmacyId,
                        initialSearchQuery: query,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'medicines',
                    name: 'medicine-search',
                    builder: (context, state) => const PharmacySearchScreen(),
                  ),
                  GoRoute(
                    path: 'medicines/:medicineId',
                    name: 'medicine-details',
                    builder: (context, state) =>
                        _RoutePlaceholder(title: 'تفاصيل الدواء'),
                  ),
                  GoRoute(
                    path: 'cart',
                    name: 'cart',
                    builder: (context, state) => const CustomerCartScreen(),
                  ),
                  GoRoute(
                    path: 'orders',
                    name: 'customer-orders',
                    builder: (context, state) => const CustomerOrdersScreen(),
                  ),
                  GoRoute(
                    path: 'orders/:orderId',
                    name: 'order-tracking',
                    builder: (context, state) {
                      final orderId = state.pathParameters['orderId'] ?? '';
                      return OrderTrackingScreen(orderId: orderId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chats,
                name: 'medical-conversations',
                builder: (context, state) => const ConversationsScreen(),
                routes: [
                  GoRoute(
                    path: ':chatId',
                    name: 'medical-conversation-details',
                    builder: (context, state) => ChatDetailsScreen(
                      chatId: state.pathParameters['chatId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => RoleNavigationShell(
          role: UserRole.pharmacy,
          navigationShell: navigationShell,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pharmacyProfile,
                name: 'pharmacy-profile',
                builder: (context, state) =>
                    _RoutePlaceholder(title: 'بيانات الصيدلية'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pharmacyHome,
                name: 'pharmacy-home',
                builder: (context, state) =>
                    _RoutePlaceholder(title: 'لوحة الصيدلية'),
                routes: [
                  GoRoute(
                    path: 'inventory',
                    name: 'inventory',
                    builder: (context, state) =>
                        _RoutePlaceholder(title: 'المخزون'),
                  ),
                  GoRoute(
                    path: 'inventory/item/:itemId',
                    name: 'inventory-item',
                    builder: (context, state) =>
                        _RoutePlaceholder(title: 'عنصر المخزون'),
                  ),
                  GoRoute(
                    path: 'orders',
                    name: 'pharmacy-orders',
                    builder: (context, state) =>
                        _RoutePlaceholder(title: 'طلبات الصيدلية'),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pharmacyChats,
                name: 'pharmacy-conversations',
                builder: (context, state) => const ConversationsScreen(),
                routes: [
                  GoRoute(
                    path: ':chatId',
                    name: 'pharmacy-conversation-details',
                    builder: (context, state) => ChatDetailsScreen(
                      chatId: state.pathParameters['chatId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/pharmacy-details',
        name: 'pharmacy-details-direct',
        redirect: (context, state) =>
            '${AppRoutes.pharmacyDiscovery}/pharmacy_al_nour',
      ),
    ],
    errorBuilder: (context, state) => _RoutePlaceholder(
      title: 'الصفحة غير موجودة',
      message: state.uri.toString(),
    ),
  );

  /// Screens that can be opened without a signed-in user.
  static bool _isPublic(String location) =>
      location == '/' ||
      location == AppRoutes.login ||
      location == AppRoutes.register ||
      location == AppRoutes.forgotPassword;

  /// Requires a resolved account before opening role-specific destinations.
  static String? _authGuard(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    if (_isPublic(location)) return null;

    final User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } on FirebaseException {
      return AppRoutes.login;
    }
    if (user == null) return AppRoutes.login;

    final destination = context.read<AuthCubit>().state.destination;
    if (destination == null) return '/';
    if (destination == AuthDestination.unauthenticated) return AppRoutes.login;
    if (destination == AuthDestination.verifyEmail) {
      return location == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmail;
    }
    if (location == AppRoutes.verifyEmail) return destination.route;

    if (location == AppRoutes.pharmacyPending) {
      return destination == AuthDestination.pharmacyPending ||
              destination == AuthDestination.pharmacyRejected
          ? null
          : destination.route;
    }
    if (location.startsWith('/chats')) {
      if (destination == AuthDestination.customerHome) return null;
      if (destination == AuthDestination.pharmacyHome) {
        return AppRoutes.pharmacyChats;
      }
      return destination.route;
    }
    if (location.startsWith('/customer') &&
        destination != AuthDestination.customerHome) {
      return destination.route;
    }
    if (location.startsWith('/pharmacy')) {
      if (destination == AuthDestination.pharmacyPending ||
          destination == AuthDestination.pharmacyRejected) {
        return AppRoutes.pharmacyPending;
      }
      if (destination != AuthDestination.pharmacyHome) {
        return destination.route;
      }
    }
    return null;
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
  static const chats = '/chats';
  static const chatDetails = '/chats/:chatId';
  static const pharmacyChats = '/pharmacy/chats';
  static const pharmacyChatDetails = '/pharmacy/chats/:chatId';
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
