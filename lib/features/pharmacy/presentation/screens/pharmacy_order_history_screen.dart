import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/customer/orders/presentation/widgets/order_status_badge.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_order_details_screen.dart';
import 'package:depi_final_project/features/pharmacy/presentation/widgets/pharmacy_contact_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyOrderHistoryScreen extends StatelessWidget {
  const PharmacyOrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('سجل طلبات الصيدلية')),
      body: BlocBuilder<PharmacyDashboardCubit, PharmacyDashboardState>(
        builder: (context, state) {
          final cubit = context.read<PharmacyDashboardCubit>();
          final orders = state.filteredHistoricalOrders;
          final completedTotal = state.historicalOrders
              .where((o) => o.status == OrderStatus.completed)
              .fold<double>(0, (sum, o) => sum + o.totalPrice);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    // Summary Bar
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMedium,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _SummaryMetric(
                            label: 'الطلبات المؤرشفة',
                            value: '${state.historicalOrders.length}',
                          ),
                          _SummaryMetric(
                            label: 'المكتملة',
                            value: '${state.stats.completedOrdersCount}',
                          ),
                          _SummaryMetric(
                            label: 'إجمالي المبيعات',
                            value: context.formatEgp(completedTotal),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: cubit.updateHistorySearchQuery,
                      decoration: const InputDecoration(
                        hintText: 'ابحث برقم الطلب أو الدواء أو الهاتف...',
                        prefixIcon: Icon(Icons.search_rounded),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: PharmacyHistoryFilter.values.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final filter = PharmacyHistoryFilter.values[index];
                          final selected = state.historyFilter == filter;
                          return ChoiceChip(
                            label: Text(filter.arabicLabel),
                            selected: selected,
                            onSelected: (_) => cubit.setHistoryFilter(filter),
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surface,
                            labelStyle: AppTextStyles.labelSmall.copyWith(
                              color: selected
                                  ? AppColors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border40),
              Expanded(
                child: orders.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                size: 48,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                state.historicalOrders.isEmpty
                                    ? 'لا توجد طلبات سابقة في السجل بعد'
                                    : 'لا توجد نتائج مطابقة للبحث أو الفلتر',
                                style: AppTextStyles.headlineSmall.copyWith(
                                  fontSize: 16,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              if (state.historicalOrders.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () {
                                    cubit
                                      ..updateHistorySearchQuery('')
                                      ..setHistoryFilter(
                                        PharmacyHistoryFilter.all,
                                      );
                                  },
                                  child: const Text('إعادة تعيين الفلاتر'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return _HistoricalOrderCard(
                            order: order,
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
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.labelLarge.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _HistoricalOrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onTap;

  const _HistoricalOrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final code = OrderDisplayHelpers.shortOrderCode(order.id);
    final addressLabel = OrderDisplayHelpers.addressLabel(
      order.deliveryAddress,
    );
    final total = OrderDisplayHelpers.finalPayableTotal(order);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        border: Border.all(color: AppColors.border40),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'طلب رقم $code',
                          style: AppTextStyles.labelLarge.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${OrderDisplayHelpers.formatDateTime(order.createdAt)} • $addressLabel',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: const Color(0xFF64748B),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OrderStatusBadge(status: order.status, compact: true),
                ],
              ),
              const Divider(height: 18, color: AppColors.surface),
              Text(
                order.items
                    .map((i) => '${i.medicineName} × ${i.quantity}')
                    .join('، '),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (order.status == OrderStatus.rejected &&
                  order.rejectionReason != null &&
                  order.rejectionReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'سبب الرفض: ${order.rejectionReason}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    PharmacyContactHelper.paymentBadgeText(
                      order.paymentMethod,
                      order.isPaid,
                    ),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    context.formatEgp(total),
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
