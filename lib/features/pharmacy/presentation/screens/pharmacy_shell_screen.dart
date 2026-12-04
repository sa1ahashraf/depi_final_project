import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/chat/presentation/screens/conversations_screen.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_dashboard_screen.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyShellScreen extends StatefulWidget {
  final int initialNavIndex;
  final PharmacyWorkspaceTab? initialWorkspaceTab;

  const PharmacyShellScreen({
    super.key,
    this.initialNavIndex = 0,
    this.initialWorkspaceTab,
  });

  @override
  State<PharmacyShellScreen> createState() => _PharmacyShellScreenState();
}

class _PharmacyShellScreenState extends State<PharmacyShellScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialNavIndex.clamp(0, 2);
    if (widget.initialWorkspaceTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<PharmacyDashboardCubit>().setWorkspaceTab(
            widget.initialWorkspaceTab!,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ChatCubit? chatCubit;
    try {
      chatCubit = context.watch<ChatCubit>();
    } catch (_) {
      chatCubit = null;
    }
    final unreadChats = chatCubit?.state.unreadConversationCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          PharmacyDashboardScreen(
            onOpenChatsTab: () => setState(() => _selectedIndex = 1),
          ),
          chatCubit != null
              ? const ConversationsScreen()
              : const Center(child: Text('المحادثات غير متاحة')),
          PharmacyProfileScreen(
            onOpenInventory: () => setState(() => _selectedIndex = 0),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: const Color(0xFF64748B),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_outlined),
            activeIcon: Icon(Icons.grid_view_rounded),
            label: 'الطلبات والمخزون',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: unreadChats > 0,
              label: Text('$unreadChats'),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            activeIcon: Badge(
              isLabelVisible: unreadChats > 0,
              label: Text('$unreadChats'),
              child: const Icon(Icons.chat_bubble_rounded),
            ),
            label: 'المحادثات',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            activeIcon: Icon(Icons.storefront_rounded),
            label: 'بيانات الصيدلية',
          ),
        ],
      ),
    );
  }
}
