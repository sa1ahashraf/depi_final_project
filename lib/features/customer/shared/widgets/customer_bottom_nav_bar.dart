import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';
import 'package:depi_final_project/features/customer/profile/presentation/screens/customer_profile_screen.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class CustomerBottomNavBar extends StatelessWidget {
  final int currentIndex;

  const CustomerBottomNavBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    CustomerCartCubit? cartCubit;
    try {
      cartCubit = context.watch<CustomerCartCubit>();
    } catch (_) {
      cartCubit = null;
    }

    CustomerOrdersCubit? ordersCubit;
    try {
      ordersCubit = context.watch<CustomerOrdersCubit>();
    } catch (_) {
      ordersCubit = null;
    }

    final cartCount = cartCubit?.state.totalItemCount ?? 0;
    final activeOrders = ordersCubit?.state.activeOrdersCount ?? 0;

    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) => _onTap(context, index),
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: const Color(0xFF64748B),
      selectedFontSize: 11.5,
      unselectedFontSize: 11,
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.local_pharmacy_outlined),
          activeIcon: Icon(Icons.local_pharmacy_rounded),
          label: l10n.pharmacies,
        ),
        BottomNavigationBarItem(
          icon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
          activeIcon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart_rounded),
          ),
          label: l10n.cart,
        ),
        BottomNavigationBarItem(
          icon: Badge(
            isLabelVisible: activeOrders > 0,
            label: Text('$activeOrders'),
            child: const Icon(Icons.receipt_long_outlined),
          ),
          activeIcon: Badge(
            isLabelVisible: activeOrders > 0,
            label: Text('$activeOrders'),
            child: const Icon(Icons.receipt_long_rounded),
          ),
          label: l10n.myOrders,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded),
          activeIcon: Icon(Icons.person_rounded),
          label: l10n.account,
        ),
      ],
    );
  }

  void _onTap(BuildContext context, int index) {
    if (index == 2 &&
        !CustomerAuthHelper.ensureAuthenticated(
          context,
          message: 'يرجى تسجيل الدخول لعرض طلباتك',
        )) {
      return;
    }
    if (index == 3 &&
        !CustomerAuthHelper.ensureAuthenticated(
          context,
          message: 'يرجى تسجيل الدخول لعرض حسابك',
        )) {
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      switch (index) {
        case 0:
          router.go(AppRoutes.pharmacyDiscovery);
          break;
        case 1:
          router.go(AppRoutes.cart);
          break;
        case 2:
          router.go(AppRoutes.customerOrders);
          break;
        case 3:
          router.go(AppRoutes.customerProfile);
          break;
      }
      return;
    }

    final Widget destination = switch (index) {
      0 => const PharmacySearchScreen(),
      1 => const CustomerCartScreen(),
      2 => const CustomerOrdersScreen(),
      _ => const CustomerProfileScreen(),
    };
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }
}
