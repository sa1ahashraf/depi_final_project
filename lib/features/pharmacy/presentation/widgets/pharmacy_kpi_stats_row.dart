import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_dashboard_stats.dart';
import 'package:flutter/material.dart';

class PharmacyKpiStatsRow extends StatelessWidget {
  final PharmacyDashboardStats stats;
  final VoidCallback? onLowStockTap;
  final VoidCallback? onAwaitingDispatchTap;

  const PharmacyKpiStatsRow({
    super.key,
    required this.stats,
    this.onLowStockTap,
    this.onAwaitingDispatchTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'طلبات اليوم',
            value: '${stats.todayOrdersCount}',
            valueColor: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'بانتظار الإرسال',
            value: '${stats.awaitingDispatchCount}',
            valueColor: AppColors.warning,
            onTap: onAwaitingDispatchTap,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'نواقص أدوية',
            value: '${stats.lowStockCount}',
            valueColor: stats.lowStockCount > 0
                ? AppColors.error
                : AppColors.success,
            onTap: onLowStockTap,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final VoidCallback? onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: const Color(0xFF475569),
                  fontSize: 11.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.headlineMedium.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
