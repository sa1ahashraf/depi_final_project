import 'package:flutter/material.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/customer/orders/presentation/widgets/order_status_badge.dart';

class ProfileOrderPreviewCard extends StatelessWidget {
  const ProfileOrderPreviewCard({
    required this.order,
    required this.onTap,
    super.key,
  });

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pharmacyName = OrderDisplayHelpers.resolvePharmacyName(
      order.pharmacyId,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5ECEB)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.local_pharmacy_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${OrderDisplayHelpers.shortOrderCode(order.id)} • $pharmacyName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        OrderDisplayHelpers.formatDateTime(order.createdAt),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: const Color(0xFF64748B),
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      OrderStatusBadge(status: order.status, compact: true),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  context.formatEgp(
                    OrderDisplayHelpers.finalPayableTotal(order),
                  ),
                  textAlign: TextAlign.end,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
