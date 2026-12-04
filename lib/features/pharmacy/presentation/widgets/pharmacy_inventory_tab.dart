import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/dialogs/app_dialogs.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_inventory_form_sheet.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_inventory_item_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyInventoryTab extends StatelessWidget {
  final PharmacyDashboardState state;

  const PharmacyInventoryTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PharmacyDashboardCubit>();
    final items = state.filteredInventory;
    final stats = state.stats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search + Add Medicine Button
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: cubit.updateInventorySearchQuery,
                decoration: const InputDecoration(
                  hintText: 'ابحث باسم الدواء أو المادة الفعالة...',
                  prefixIcon: Icon(Icons.search_rounded),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: () => PharmacyInventoryFormSheet.show(context),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('إضافة دواء'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusXLarge,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Low-Stock Warning Banner
        if (stats.lowStockCount > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warning15,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يوجد ${stats.lowStockCount} صنف منخفض أو منتهي الكمية (${stats.outOfStockCount} نفد بالكامل).',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: const Color(0xFF92400E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (state.inventoryFilter != PharmacyInventoryFilter.lowStock)
                  TextButton(
                    onPressed: () => cubit.setInventoryFilter(
                      PharmacyInventoryFilter.lowStock,
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'عرض النواقص',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Stock Filter Chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: PharmacyInventoryFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = PharmacyInventoryFilter.values[index];
              final selected = state.inventoryFilter == filter;
              return ChoiceChip(
                label: Text(filter.arabicLabel),
                selected: selected,
                onSelected: (_) => cubit.setInventoryFilter(filter),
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

        // Inventory Items
        if (items.isEmpty)
          _EmptyInventory(
            hasAnyInventory: state.inventory.isNotEmpty,
            onAddTap: () => PharmacyInventoryFormSheet.show(context),
            onResetFilters: () {
              cubit
                ..updateInventorySearchQuery('')
                ..setInventoryFilter(PharmacyInventoryFilter.all)
                ..setInventoryCategory('الكل');
            },
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final isProcessing = state.processingInventoryIds.contains(
                item.id,
              );
              return PharmacyInventoryItemCard(
                item: item,
                isProcessing: isProcessing,
                onEdit: () => PharmacyInventoryFormSheet.show(
                  context,
                  existingItem: item,
                ),
                onDelete: () => _confirmDelete(context, cubit, item),
                onQuickQuantityChange: (nextQty) {
                  cubit.updateInventoryStockAndPrice(
                    itemId: item.id,
                    price: item.price,
                    quantity: nextQty,
                    isAvailable: nextQty > item.reservedQuantity,
                  );
                },
              );
            },
          ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PharmacyDashboardCubit cubit,
    PharmacyInventoryItemModel item,
  ) async {
    if (item.reservedQuantity > 0) {
      await cubit.deleteInventoryItem(item.id);
      return;
    }
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: 'حذف الدواء',
      message: 'هل أنت متأكد من حذف "${item.name}" من مخزون الصيدلية؟',
    );
    if (confirmed == true) {
      await cubit.deleteInventoryItem(item.id);
    }
  }
}

class _EmptyInventory extends StatelessWidget {
  final bool hasAnyInventory;
  final VoidCallback onAddTap;
  final VoidCallback onResetFilters;

  const _EmptyInventory({
    required this.hasAnyInventory,
    required this.onAddTap,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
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
              Icons.inventory_2_outlined,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasAnyInventory
                ? 'لا توجد أصناف تطابق البحث أو التصفية'
                : 'المخزون فارغ حالياً',
            style: AppTextStyles.headlineSmall.copyWith(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            hasAnyInventory
                ? 'جرّب تعديل كلمات البحث أو الفلاتر.'
                : 'ابدأ بإضافة الأدوية المتوفرة في صيدليتك لاستقبال الطلبات.',
            style: AppTextStyles.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          if (hasAnyInventory)
            TextButton(
              onPressed: onResetFilters,
              child: const Text('إعادة تعيين الفلاتر'),
            )
          else
            ElevatedButton.icon(
              onPressed: onAddTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة أول دواء'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(180, 44)),
            ),
        ],
      ),
    );
  }
}
