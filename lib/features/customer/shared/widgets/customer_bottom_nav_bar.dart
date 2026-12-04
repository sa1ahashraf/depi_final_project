import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/features/chat/presentation/screens/conversations_screen.dart';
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
    return Directionality(
      textDirection: TextDirection.ltr,
      child: BottomNavigationBar(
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
            icon: const Icon(Icons.person_outline_rounded),
            activeIcon: const Icon(Icons.person_rounded),
            label: l10n.account,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home_rounded),
            label: l10n.homeTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            activeIcon: const Icon(Icons.chat_bubble_rounded),
            label: l10n.conversationsTab,
          ),
        ],
      ),
    );
  }

  void _onTap(BuildContext context, int index) {
    if ((index == 0 || index == 2) &&
        !CustomerAuthHelper.ensureAuthenticated(
          context,
          message: 'يرجى تسجيل الدخول للمتابعة',
        )) {
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      switch (index) {
        case 0:
          router.go(AppRoutes.customerProfile);
          break;
        case 1:
          router.go(AppRoutes.customerHome);
          break;
        case 2:
          router.go(AppRoutes.chats);
          break;
      }
      return;
    }

    final Widget destination = switch (index) {
      0 => const CustomerProfileScreen(),
      1 => const PharmacySearchScreen(),
      _ => const ConversationsScreen(),
    };
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destination));
  }
}
