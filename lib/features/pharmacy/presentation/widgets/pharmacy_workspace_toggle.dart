import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:flutter/material.dart';

class PharmacyWorkspaceToggle extends StatelessWidget {
  final PharmacyWorkspaceTab selectedTab;
  final int incomingOrdersCount;
  final ValueChanged<PharmacyWorkspaceTab> onChanged;

  const PharmacyWorkspaceToggle({
    super.key,
    required this.selectedTab,
    required this.incomingOrdersCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: Border.all(color: AppColors.border40),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleSegment(
              label: 'الطلبات الواردة ($incomingOrdersCount)',
              icon: Icons.receipt_long_rounded,
              selected: selectedTab == PharmacyWorkspaceTab.incomingOrders,
              onTap: () => onChanged(PharmacyWorkspaceTab.incomingOrders),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ToggleSegment(
              label: 'المخزون والكتالوج',
              icon: Icons.inventory_2_outlined,
              selected: selectedTab == PharmacyWorkspaceTab.inventory,
              onTap: () => onChanged(PharmacyWorkspaceTab.inventory),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppColors.white : AppColors.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: selected ? AppColors.white : AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
