import 'package:flutter/material.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/features/chat/presentation/screens/conversations_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';

class CustomerMainShellScreen extends StatefulWidget {
  const CustomerMainShellScreen({super.key, this.pharmacySearchRepository});

  final PharmacySearchRepository? pharmacySearchRepository;

  @override
  State<CustomerMainShellScreen> createState() =>
      _CustomerMainShellScreenState();
}

class _CustomerMainShellScreenState extends State<CustomerMainShellScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: IndexedStack(
        index: _selectedIndex,
        children: [
          PharmacySearchScreen(repository: widget.pharmacySearchRepository),
          const CustomerOrdersScreen(),
          const ConversationsScreen(),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        key: const Key('customer_main_navigation_bar'),
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'طلباتي',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            label: 'المحادثات',
          ),
        ],
      ),
    );
  }
}
