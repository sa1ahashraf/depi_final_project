import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

/// "حساب عميل" / "حساب صيدلية" segmented switch.
class AuthRoleToggle extends StatelessWidget {
  const AuthRoleToggle({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      border: Border.all(color: AppColors.border40),
    ),
    child: Row(
      children: [
        Expanded(
          child: _Segment(
            label: 'حساب عميل',
            icon: Icons.person_outline,
            selected: selected == UserRole.customer,
            onTap: enabled ? () => onChanged(UserRole.customer) : null,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _Segment(
            label: 'حساب صيدلية',
            icon: Icons.storefront_outlined,
            selected: selected == UserRole.pharmacy,
            onTap: enabled ? () => onChanged(UserRole.pharmacy) : null,
          ),
        ),
      ],
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.white : AppColors.textPrimary;
    return AnimatedContainer(
      duration: AppDimensions.stateChangeDuration,
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
