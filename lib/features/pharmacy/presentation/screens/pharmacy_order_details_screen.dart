import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/customer/orders/presentation/widgets/order_status_badge.dart';
import 'package:depi_final_project/features/customer/orders/presentation/widgets/order_tracking_timeline.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_dashboard_stats.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_order_transitions.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_contact_helper.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_rejection_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyOrderDetailsScreen extends StatelessWidget {
  final String orderId;
  final OrderModel? initialOrder;

  const PharmacyOrderDetailsScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'تفاصيل الطلب ${OrderDisplayHelpers.shortOrderCode(orderId)}',
        ),
      ),
      body: BlocConsumer<PharmacyDashboardCubit, PharmacyDashboardState>(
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
          OrderModel? order = initialOrder;
          for (final candidate in state.orders) {
            if (candidate.id == orderId) {
              order = candidate;
              break;
            }
          }

          if (order == null) {
            return const AppEmptyState(
              message: 'لم يتم العثور على بيانات هذا الطلب',
              icon: Icons.receipt_long_outlined,
            );
          }

          final currentOrder = order;
          final isProcessing = state.processingOrderIds.contains(
            currentOrder.id,
          );
          final subtotal = OrderDisplayHelpers.itemsSubtotal(currentOrder);
          final total = OrderDisplayHelpers.finalPayableTotal(currentOrder);
          final addressLabel = OrderDisplayHelpers.addressLabel(
            currentOrder.deliveryAddress,
          );
          final addressLine = OrderDisplayHelpers.addressLine(
            currentOrder.deliveryAddress,
          );
          final phone = OrderDisplayHelpers.addressPhone(
            currentOrder.deliveryAddress,
          );
          final customerName =
              PharmacyContactHelper.resolvedCustomerName(
                context,
                customerId: currentOrder.customerId,
                pharmacyId: currentOrder.pharmacyId,
                deliveryAddress: currentOrder.deliveryAddress,
              ) ??
              'عميل ($addressLabel)';

          final primaryNext = PharmacyOrderTransitions.primaryNextStatus(
            currentOrder.status,
          );
          final primaryLabel = PharmacyOrderTransitions.primaryActionLabel(
            currentOrder.status,
          );
          final rejectionBlockedReason =
              PharmacyOrderTransitions.rejectionBlockedReason(currentOrder);

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimensions.pageMargin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Order Header Summary
                      _CardContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'طلب ${OrderDisplayHelpers.shortOrderCode(currentOrder.id)}',
                                    style: AppTextStyles.headlineSmall.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                OrderStatusBadge(status: currentOrder.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'تاريخ الطلب: ${OrderDisplayHelpers.formatDateTime(currentOrder.createdAt)}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              'آخر تحديث: ${OrderDisplayHelpers.formatDateTime(currentOrder.updatedAt)}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      OrderTrackingTimeline(order: currentOrder),

                      const SizedBox(height: 12),

                      // Customer & Delivery Info
                      _CardContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    customerName,
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: Color(0xFF64748B),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '$addressLabel • $addressLine',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                            if (phone.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone_outlined,
                                    color: Color(0xFF64748B),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(phone, style: AppTextStyles.bodyMedium),
                                ],
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (phone.isNotEmpty)
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          PharmacyContactHelper.callCustomer(
                                            context,
                                            phone,
                                          ),
                                      icon: const Icon(
                                        Icons.call_outlined,
                                        size: 17,
                                      ),
                                      label: const Text('اتصال بالعميل'),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                      ),
                                    ),
                                  ),
                                if (phone.isNotEmpty) const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        PharmacyContactHelper.openCustomerChat(
                                          context,
                                          customerId: currentOrder.customerId,
                                          pharmacyId: currentOrder.pharmacyId,
                                        ),
                                    icon: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('محادثة العميل'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Ordered Medicines + Live Inventory Check
                      _CardContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الأدوية المطلوبة (${currentOrder.items.length})',
                              style: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Divider(height: 20, color: AppColors.surface),
                            for (
                              var i = 0;
                              i < currentOrder.items.length;
                              i++
                            ) ...[
                              _OrderItemStockRow(
                                item: currentOrder.items[i],
                                state: state,
                              ),
                              if (i < currentOrder.items.length - 1)
                                const Divider(
                                  height: 16,
                                  color: AppColors.surface,
                                ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Payment Breakdown
                      _CardContainer(
                        child: Column(
                          children: [
                            _CostRow(
                              label: 'مجموع الأدوية',
                              value: context.formatEgp(subtotal),
                            ),
                            const SizedBox(height: 6),
                            _CostRow(
                              label: 'رسوم التوصيل',
                              value: context.formatEgp(
                                currentOrder.deliveryFee,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _CostRow(
                              label: 'حالة الدفع',
                              value: currentOrder.isRefunded
                                  ? 'تم الاسترداد (${currentOrder.paymentMethodLabel})'
                                  : currentOrder.isPaid
                                  ? 'مدفوع (${currentOrder.paymentMethodLabel})'
                                  : currentOrder.paymentMethodLabel,
                            ),
                            if (currentOrder.paymentTransactionId != null &&
                                currentOrder
                                    .paymentTransactionId!
                                    .isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _CostRow(
                                label: 'مرجع العملية',
                                value: currentOrder.paymentTransactionId!,
                              ),
                            ],
                            const Divider(
                              height: 20,
                              color: AppColors.border40,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'الإجمالي النهائي',
                                  style: AppTextStyles.headlineSmall.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  context.formatEgp(total),
                                  style: AppTextStyles.headlineSmall.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      if (currentOrder.status == OrderStatus.pending &&
                          rejectionBlockedReason != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warning15,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusMedium,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  rejectionBlockedReason,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              if (!currentOrder.status.isFinal &&
                  primaryNext != null &&
                  primaryLabel != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    border: Border(top: BorderSide(color: AppColors.border40)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: isProcessing
                                ? null
                                : () => context
                                      .read<PharmacyDashboardCubit>()
                                      .updateOrderStatus(
                                        currentOrder.id,
                                        primaryNext,
                                      ),
                            child: isProcessing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : Text(primaryLabel),
                          ),
                        ),
                        if (currentOrder.status == OrderStatus.pending &&
                            rejectionBlockedReason == null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isProcessing
                                  ? null
                                  : () async {
                                      final reason =
                                          await PharmacyRejectionDialog.show(
                                            context,
                                            orderCode:
                                                OrderDisplayHelpers.shortOrderCode(
                                                  currentOrder.id,
                                                ),
                                          );
                                      if (reason != null && context.mounted) {
                                        await context
                                            .read<PharmacyDashboardCubit>()
                                            .updateOrderStatus(
                                              currentOrder.id,
                                              OrderStatus.rejected,
                                              rejectionReason: reason,
                                            );
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                              ),
                              child: const Text('رفض'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CardContainer extends StatelessWidget {
  final Widget child;

  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        border: Border.all(color: AppColors.border40),
      ),
      child: child,
    );
  }
}

class _OrderItemStockRow extends StatelessWidget {
  final dynamic item;
  final PharmacyDashboardState state;

  const _OrderItemStockRow({required this.item, required this.state});

  @override
  Widget build(BuildContext context) {
    int? availableInStock;
    for (final inv in state.inventory) {
      if (inv.medicineId == item.medicineId ||
          inv.name.trim().toLowerCase() ==
              item.medicineName.toString().trim().toLowerCase()) {
        availableInStock = inv.availableQuantity;
        break;
      }
    }

    final isLow =
        availableInStock != null &&
        availableInStock <= PharmacyDashboardStats.defaultLowStockThreshold;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.medicineName as String,
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${item.strength} • ${context.formatEgp(item.unitPrice as num)} × ${item.quantity}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              if (availableInStock != null)
                Text(
                  'المتاح بالمخزون: $availableInStock',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isLow ? AppColors.warning : AppColors.success,
                  ),
                ),
            ],
          ),
        ),
        Text(
          context.formatEgp(item.subtotal as num),
          style: AppTextStyles.labelLarge.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CostRow extends StatelessWidget {
  final String label;
  final String value;

  const _CostRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
