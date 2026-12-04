import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/dialogs/app_dialogs.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_order_transitions.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_order_details_screen.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_contact_helper.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_incoming_order_card.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_rejection_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class PharmacyIncomingOrdersTab extends StatelessWidget {
  final PharmacyDashboardState state;

  const PharmacyIncomingOrdersTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PharmacyDashboardCubit>();
    final orders = state.filteredIncomingOrders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header Row (matching reference layout)
        Row(
          children: [
            Expanded(
              child: Text(
                'الطلبات النشطة (الأحدث أولاً):',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push(AppRoutes.pharmacyOrders);
                }
              },
              icon: const Icon(Icons.history_rounded, size: 16),
              label: const Text('سجل الطلبات'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'تحديث تلقائي',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Search Field
        TextField(
          onChanged: cubit.updateOrdersSearchQuery,
          decoration: const InputDecoration(
            hintText: 'ابحث برقم الطلب أو الهاتف أو اسم الدواء...',
            prefixIcon: Icon(Icons.search_rounded),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),

        const SizedBox(height: 10),

        // Status Filter Chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: PharmacyIncomingFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = PharmacyIncomingFilter.values[index];
              final selected = state.incomingFilter == filter;
              return ChoiceChip(
                label: Text(filter.arabicLabel),
                selected: selected,
                onSelected: (_) => cubit.setIncomingFilter(filter),
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                labelStyle: AppTextStyles.labelSmall.copyWith(
                  color: selected ? AppColors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        // Orders List or Empty State
        if (orders.isEmpty)
          _EmptyIncomingOrders(
            hasActiveOrders: state.activeOrders.isNotEmpty,
            onResetFilters: () {
              cubit
                ..updateOrdersSearchQuery('')
                ..setIncomingFilter(PharmacyIncomingFilter.all);
            },
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final isProcessing = state.processingOrderIds.contains(order.id);
              final primaryNext = PharmacyOrderTransitions.primaryNextStatus(
                order.status,
              );

              return PharmacyIncomingOrderCard(
                order: order,
                lowStockWarnings: state.lowStockWarningsForOrder(order),
                isProcessing: isProcessing,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BlocProvider.value(
                      value: cubit,
                      child: PharmacyOrderDetailsScreen(
                        orderId: order.id,
                        initialOrder: order,
                      ),
                    ),
                  ),
                ),
                onPrimaryAction: primaryNext == null
                    ? null
                    : () => _handlePrimaryTransition(
                        context,
                        cubit,
                        order,
                        primaryNext,
                      ),
                onReject: order.status == OrderStatus.pending
                    ? () => _handleReject(context, cubit, order)
                    : null,
                onOpenChat: () => PharmacyContactHelper.openCustomerChat(
                  context,
                  customerId: order.customerId,
                  pharmacyId: order.pharmacyId,
                ),
                onViewLowStock: () => cubit.openLowStockInventory(),
              );
            },
          ),
      ],
    );
  }

  Future<void> _handlePrimaryTransition(
    BuildContext context,
    PharmacyDashboardCubit cubit,
    OrderModel order,
    OrderStatus nextStatus,
  ) async {
    if (nextStatus == OrderStatus.completed) {
      final confirmed = await DialogHelper.showConfirmation(
        context,
        title: PharmacyContactHelper.statusActionConfirmTitle(nextStatus),
        message:
            'هل تم تسليم الطلب ${OrderDisplayHelpers.shortOrderCode(order.id)} للعميل بالفعل؟',
      );
      if (confirmed != true) return;
    }
    await cubit.updateOrderStatus(order.id, nextStatus);
  }

  Future<void> _handleReject(
    BuildContext context,
    PharmacyDashboardCubit cubit,
    OrderModel order,
  ) async {
    final blocked = PharmacyOrderTransitions.rejectionBlockedReason(order);
    if (blocked != null) {
      await cubit.updateOrderStatus(
        order.id,
        OrderStatus.rejected,
        rejectionReason: 'blocked',
      );
      return;
    }

    final reason = await PharmacyRejectionDialog.show(
      context,
      orderCode: OrderDisplayHelpers.shortOrderCode(order.id),
    );
    if (reason != null && context.mounted) {
      await cubit.updateOrderStatus(
        order.id,
        OrderStatus.rejected,
        rejectionReason: reason,
      );
    }
  }
}

class _EmptyIncomingOrders extends StatelessWidget {
  final bool hasActiveOrders;
  final VoidCallback onResetFilters;

  const _EmptyIncomingOrders({
    required this.hasActiveOrders,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasActiveOrders
                ? 'لا توجد طلبات مطابقة للبحث أو التصفية'
                : 'لا توجد طلبات واردة نشطة حالياً',
            style: AppTextStyles.headlineSmall.copyWith(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveOrders
                ? 'جرّب تغيير حالة الفلتر أو البحث بكلمة أخرى.'
                : 'ستظهر الطلبات الجديدة هنا فور إرسالها من العملاء.',
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
          if (hasActiveOrders) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onResetFilters,
              child: const Text('إعادة تعيين الفلاتر'),
            ),
          ],
        ],
      ),
    );
  }
}
