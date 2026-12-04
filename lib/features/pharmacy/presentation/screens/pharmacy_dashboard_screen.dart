import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_dashboard_header.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_incoming_orders_tab.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_inventory_tab.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_kpi_stats_row.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_workspace_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyDashboardScreen extends StatelessWidget {
  final VoidCallback? onOpenChatsTab;

  const PharmacyDashboardScreen({super.key, this.onOpenChatsTab});

  @override
  Widget build(BuildContext context) {
    var unreadChatsCount = 0;
    try {
      final chatState = context.watch<ChatCubit>().state;
      unreadChatsCount = chatState.unreadConversationCount;
    } catch (_) {
      unreadChatsCount = 0;
    }

    return BlocConsumer<PharmacyDashboardCubit, PharmacyDashboardState>(
      listenWhen: (previous, current) =>
          (previous.errorMessage != current.errorMessage &&
              current.errorMessage != null) ||
          (previous.successMessage != current.successMessage &&
              current.successMessage != null),
      listener: (context, state) {
        if (state.errorMessage != null) {
          AppFeedback.showSnackBar(
            context,
            state.errorMessage!,
            type: FeedbackType.error,
          );
          context.read<PharmacyDashboardCubit>().clearMessages();
        } else if (state.successMessage != null) {
          AppFeedback.showSnackBar(
            context,
            state.successMessage!,
            type: FeedbackType.success,
          );
          context.read<PharmacyDashboardCubit>().clearMessages();
        }
      },
      builder: (context, state) {
        if (state.status == PharmacyDashboardStatus.loading &&
            state.pharmacy == null &&
            state.orders.isEmpty &&
            state.inventory.isEmpty) {
          return const AppLoadingIndicator(
            message: 'جاري تحميل لوحة الصيدلية...',
          );
        }

        if (state.status == PharmacyDashboardStatus.error &&
            state.pharmacy == null &&
            state.orders.isEmpty &&
            state.inventory.isEmpty) {
          return AppErrorWidget(
            message: state.errorMessage ?? 'تعذر تحميل بيانات الصيدلية',
            onRetry: () => context.read<PharmacyDashboardCubit>().refresh(),
          );
        }

        final cubit = context.read<PharmacyDashboardCubit>();
        final stats = state.stats;

        return SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: cubit.refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.pageMargin,
                AppDimensions.spacingMedium,
                AppDimensions.pageMargin,
                AppDimensions.spacingLarge,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PharmacyDashboardHeader(
                    pharmacy: state.pharmacy,
                    unreadChatsCount: unreadChatsCount,
                    onChatTap: onOpenChatsTab ?? () {},
                  ),
                  const SizedBox(height: 16),
                  PharmacyKpiStatsRow(
                    stats: stats,
                    onAwaitingDispatchTap: () {
                      cubit.setWorkspaceTab(
                        PharmacyWorkspaceTab.incomingOrders,
                      );
                    },
                    onLowStockTap: () => cubit.openLowStockInventory(),
                  ),
                  const SizedBox(height: 16),
                  PharmacyWorkspaceToggle(
                    selectedTab: state.workspaceTab,
                    incomingOrdersCount: state.activeOrders.length,
                    onChanged: cubit.setWorkspaceTab,
                  ),
                  const SizedBox(height: 16),
                  if (state.workspaceTab == PharmacyWorkspaceTab.incomingOrders)
                    PharmacyIncomingOrdersTab(state: state)
                  else
                    PharmacyInventoryTab(state: state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
