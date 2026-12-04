import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_dashboard_stats.dart';
import 'package:flutter/material.dart';

class PharmacyInventoryItemCard extends StatelessWidget {
  final PharmacyInventoryItemModel item;
  final bool isProcessing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<int> onQuickQuantityChange;

  const PharmacyInventoryItemCard({
    super.key,
    required this.item,
    this.isProcessing = false,
    required this.onEdit,
    required this.onDelete,
    required this.onQuickQuantityChange,
  });

  @override
  Widget build(BuildContext context) {
    final available = item.availableQuantity;
    final isOutOfStock = available <= 0 || !item.isAvailable;
    final isLowStock =
        !isOutOfStock &&
        available <= PharmacyDashboardStats.defaultLowStockThreshold;
    final canDecrement = item.quantity > item.reservedQuantity && !isProcessing;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        border: Border.all(
          color: isOutOfStock
              ? AppColors.error.withValues(alpha: 0.35)
              : isLowStock
              ? AppColors.warning.withValues(alpha: 0.45)
              : AppColors.border40,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusDefault,
                  ),
                ),
                child: Icon(
                  _formIcon(item.form),
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (item.genericName.isNotEmpty)
                      Text(
                        item.genericName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _InfoChip(label: item.category),
                        _InfoChip(label: item.unitDescription),
                        if (!item.publicVisible)
                          const _InfoChip(
                            label: 'مخفي عن العملاء',
                            backgroundColor: Color(0xFFF1F5F9),
                            textColor: Color(0xFF475569),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.price > 0
                        ? context.formatEgp(item.price)
                        : 'غير مسعّر',
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _StockBadge(
                    available: available,
                    isOutOfStock: isOutOfStock,
                    isLowStock: isLowStock,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.surface),
          const SizedBox(height: 10),

          Row(
            children: [
              // Quick Quantity Stepper
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: canDecrement
                          ? () => onQuickQuantityChange(item.quantity - 1)
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                      tooltip: 'إنقاص الكمية',
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: isProcessing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              '${item.quantity}',
                              style: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    IconButton(
                      onPressed: isProcessing
                          ? null
                          : () => onQuickQuantityChange(item.quantity + 1),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      tooltip: 'زيادة الكمية',
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.reservedQuantity > 0) ...[
                const SizedBox(width: 8),
                Text(
                  'محجوز: ${item.reservedQuantity}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const Spacer(),
              IconButton(
                onPressed: isProcessing ? null : onEdit,
                tooltip: 'تعديل الدواء والسعر',
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
              IconButton(
                onPressed: isProcessing ? null : onDelete,
                tooltip: 'حذف من المخزون',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: item.reservedQuantity > 0
                      ? const Color(0xFF94A3B8)
                      : AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _formIcon(MedicineForm form) => switch (form) {
    MedicineForm.capsule => Icons.healing_outlined,
    MedicineForm.syrup => Icons.local_drink_outlined,
    MedicineForm.injection => Icons.vaccines_outlined,
    MedicineForm.drops => Icons.water_drop_outlined,
    MedicineForm.spray => Icons.air_rounded,
    _ => Icons.medication_outlined,
  };
}

class _StockBadge extends StatelessWidget {
  final int available;
  final bool isOutOfStock;
  final bool isLowStock;

  const _StockBadge({
    required this.available,
    required this.isOutOfStock,
    required this.isLowStock,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = isOutOfStock
        ? (const Color(0xFFFEE2E2), AppColors.error, 'نفد المخزون')
        : isLowStock
        ? (AppColors.warning15, AppColors.warning, 'نقص: متبقي $available')
        : (AppColors.success15, AppColors.success, 'متوفر: $available');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _InfoChip({
    required this.label,
    this.backgroundColor = AppColors.surface,
    this.textColor = AppColors.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: textColor,
          fontSize: 10.5,
        ),
      ),
    );
  }
}
