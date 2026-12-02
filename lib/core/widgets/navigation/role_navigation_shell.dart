import 'dart:async';

import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RoleNavigationShell extends StatefulWidget {
  final UserRole role;
  final StatefulNavigationShell navigationShell;

  const RoleNavigationShell({
    super.key,
    required this.role,
    required this.navigationShell,
  });

  @override
  State<RoleNavigationShell> createState() => _RoleNavigationShellState();
}

class _RoleNavigationShellState extends State<RoleNavigationShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<ChatCubit>().loadConversations(refresh: true));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) {
          final unreadCount = state.role == widget.role
              ? state.unreadConversationCount
              : 0;
          return RoleBottomNavigationBar(
            role: widget.role,
            currentIndex: widget.navigationShell.currentIndex,
            unreadConversationCount: unreadCount,
            onTap: (index) {
              widget.navigationShell.goBranch(
                index,
                initialLocation: index == widget.navigationShell.currentIndex,
              );
            },
          );
        },
      ),
    );
  }
}

class RoleBottomNavigationBar extends StatelessWidget {
  final UserRole role;
  final int currentIndex;
  final int unreadConversationCount;
  final ValueChanged<int> onTap;

  const RoleBottomNavigationBar({
    super.key,
    required this.role,
    required this.currentIndex,
    required this.unreadConversationCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final homeLabel = role == UserRole.customer ? 'الرئيسية' : 'لوحة التحكم';
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded),
          activeIcon: Icon(Icons.person_rounded),
          label: 'حسابي',
        ),
        BottomNavigationBarItem(
          icon: Icon(
            role == UserRole.customer
                ? Icons.home_outlined
                : Icons.dashboard_outlined,
          ),
          activeIcon: Icon(
            role == UserRole.customer ? Icons.home_rounded : Icons.dashboard,
          ),
          label: homeLabel,
        ),
        BottomNavigationBarItem(
          icon: _ChatNavigationIcon(count: unreadConversationCount),
          activeIcon: _ChatNavigationIcon(
            count: unreadConversationCount,
            active: true,
          ),
          label: 'المحادثات',
        ),
      ],
    );
  }
}

class _ChatNavigationIcon extends StatelessWidget {
  final int count;
  final bool active;

  const _ChatNavigationIcon({required this.count, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          active
              ? Icons.chat_bubble_rounded
              : Icons.chat_bubble_outline_rounded,
        ),
        if (count > 0)
          PositionedDirectional(
            top: -AppDimensions.spacingXSmall,
            end: -AppDimensions.spacingSmall,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.error,
                border: Border.all(color: AppColors.white, width: 1.5),
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
