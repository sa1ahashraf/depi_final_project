import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/customer/orders/presentation/widgets/order_status_badge.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_order_transitions.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_contact_helper.dart';
import 'package:flutter/material.dart';

class PharmacyIncomingOrderCard extends StatelessWidget {
  final OrderModel order;
  final List<String> lowStockWarnings;
  final bool isProcessing;
  final VoidCallback onTap;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onReject;
  final VoidCallback? onOpenChat;
  final VoidCallback? onViewLowStock;

  const PharmacyIncomingOrderCard({
    super.key,
    required this.order,
    this.lowStockWarnings = const [],
    this.isProcessing = false,
    required this.onTap,
    this.onPrimaryAction,
    this.onReject,
    this.onOpenChat,
    this.onViewLowStock,
  });

  @override
  Widget build(BuildContext context) {
    final orderCode = OrderDisplayHelpers.shortOrderCode(order.id);
    final total = OrderDisplayHelpers.finalPayableTotal(order);
    final addressLabel = OrderDisplayHelpers.addressLabel(
      order.deliveryAddress,
    );
    final addressLine = OrderDisplayHelpers.addressLine(order.deliveryAddress);
    final phone = OrderDisplayHelpers.addressPhone(order.deliveryAddress);
    final customerName =
        PharmacyContactHelper.resolvedCustomerName(
          context,
          customerId: order.customerId,
          pharmacyId: order.pharmacyId,
          deliveryAddress: order.deliveryAddress,
        ) ??
        'عميل ($addressLabel)';

    final paymentBadge = PharmacyContactHelper.paymentBadgeText(
      order.paymentMethod,
      order.isPaid,
    );
    final primaryNext = PharmacyOrderTransitions.primaryNextStatus(
      order.status,
    );
    final primaryLabel = PharmacyOrderTransitions.primaryActionLabel(
      order.status,
    );
    final canReject = PharmacyOrderTransitions.canReject(order);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        border: Border.all(
          color: order.status == OrderStatus.pending
              ? AppColors.primary30
              : AppColors.border60,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row: Order Code + Payment Badge + Total Price
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'طلب رقم $orderCode',
                            style: AppTextStyles.headlineSmall.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          _PaymentPill(
                            label: paymentBadge,
                            isPaidOnline:
                                order.isPaid &&
                                order.paymentMethod != 'cash_on_delivery',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.formatEgp(total),
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Meta row: Relative time + Status badge / payment verification
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${PharmacyContactHelper.relativeTimeArabic(order.createdAt)} • $addressLabel',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: const Color(0xFF64748B),
                          fontSize: 11.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (order.isPaid)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'تم التحقق من الدفع',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    else
                      OrderStatusBadge(status: order.status, compact: true),
                  ],
                ),

                if (order.isPaid) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OrderStatusBadge(
                      status: order.status,
                      compact: true,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Customer Info Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              customerName,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (phone.isNotEmpty)
                            InkWell(
                              onTap: () => PharmacyContactHelper.callCustomer(
                                context,
                                phone,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.phone_outlined,
                                      size: 14,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      phone,
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              addressLine,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: const Color(0xFF475569),
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Order Items
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.medicineName} • (${item.strength})',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'الكمية: ${item.quantity} (${context.formatEgp(item.subtotal)})',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: const Color(0xFF334155),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Delivery Fee Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'خدمة التوصيل',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      context.formatEgp(order.deliveryFee),
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),

                // Low-stock Warning Banner
                if (lowStockWarnings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning15,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusDefault,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'دواء مطلوب قرب يخلص: ${lowStockWarnings.join('، ')}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: const Color(0xFF92400E),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (onViewLowStock != null)
                          TextButton(
                            onPressed: onViewLowStock,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'المخزون',
                              style: TextStyle(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Actions Row
                Row(
                  children: [
                    if (primaryNext != null &&
                        primaryLabel != null &&
                        onPrimaryAction != null)
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: isProcessing ? null : onPrimaryAction,
                          icon: isProcessing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : Icon(_iconForStatus(primaryNext), size: 17),
                          label: Text(
                            primaryLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusFull,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (primaryNext != null &&
                        (canReject && onReject != null ||
                            onOpenChat != null)) ...[
                      const SizedBox(width: 10),
                    ],
                    if (order.status == OrderStatus.pending &&
                        canReject &&
                        onReject != null)
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: isProcessing ? null : onReject,
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('رفض الطلب'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusFull,
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (onOpenChat != null)
                      Expanded(
                        flex: 3,
                        child: OutlinedButton.icon(
                          onPressed: isProcessing ? null : onOpenChat,
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 16,
                          ),
                          label: const Text(
                            'فتح شات مع العميل',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.border40),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusFull,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForStatus(OrderStatus next) => switch (next) {
    OrderStatus.accepted => Icons.check_circle_outline_rounded,
    OrderStatus.preparing => Icons.medication_liquid_rounded,
    OrderStatus.ready => Icons.delivery_dining_rounded,
    OrderStatus.completed => Icons.verified_rounded,
    _ => Icons.arrow_forward_rounded,
  };
}

class _PaymentPill extends StatelessWidget {
  final String label;
  final bool isPaidOnline;

  const _PaymentPill({required this.label, required this.isPaidOnline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isPaidOnline ? AppColors.warning15 : AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: isPaidOnline ? AppColors.warning : AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
