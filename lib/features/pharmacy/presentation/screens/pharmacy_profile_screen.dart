import 'package:depi_final_project/core/localization/locale_switcher.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/buttons/app_buttons.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/core/widgets/dialogs/app_dialogs.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_order_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class PharmacyProfileScreen extends StatelessWidget {
  final VoidCallback? onOpenInventory;

  const PharmacyProfileScreen({super.key, this.onOpenInventory});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<PharmacyDashboardCubit, PharmacyDashboardState>(
        builder: (context, state) {
          final pharmacy = state.pharmacy;
          final cubit = context.read<PharmacyDashboardCubit>();
          final stats = state.stats;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'بيانات الصيدلية',
                  style: AppTextStyles.headlineSmall.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),

                // Pharmacy Header Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusLarge,
                    ),
                    border: Border.all(color: AppColors.border40),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusMedium,
                              ),
                            ),
                            child: const Icon(
                              Icons.local_pharmacy_rounded,
                              color: AppColors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pharmacy?.name ?? 'الصيدلية',
                                  style: AppTextStyles.headlineSmall.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (pharmacy?.email.isNotEmpty == true)
                                  Text(
                                    pharmacy!.email,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                if (pharmacy?.phone.isNotEmpty == true)
                                  Text(
                                    pharmacy!.phone,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: pharmacy == null
                                ? null
                                : () => _showEditProfileSheet(
                                    context,
                                    cubit,
                                    pharmacy.name,
                                    pharmacy.phone,
                                    pharmacy.address,
                                    pharmacy.deliveryTime,
                                  ),
                            tooltip: 'تعديل بيانات الصيدلية',
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      if (pharmacy?.address.isNotEmpty == true) ...[
                        const Divider(height: 20, color: AppColors.surface),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                pharmacy!.address,
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Availability Switch Card
                Material(
                  color: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusLarge,
                    ),
                    side: const BorderSide(color: AppColors.border40),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile.adaptive(
                    title: const Text('استقبال الطلبات حالياً'),
                    subtitle: Text(
                      (pharmacy?.isOpen ?? true)
                          ? 'الصيدلية ظاهرة كمتاحة لاستقبال الطلبات'
                          : 'تم إيقاف استقبال الطلبات الجديدة مؤقتاً',
                    ),
                    value: pharmacy?.isOpen ?? true,
                    activeTrackColor: AppColors.primary,
                    onChanged: state.isMutating || pharmacy == null
                        ? null
                        : (val) => cubit.togglePharmacyOpen(val),
                  ),
                ),

                const SizedBox(height: 12),

                // Quick Stats + Navigation
                Material(
                  color: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusLarge,
                    ),
                    side: const BorderSide(color: AppColors.border40),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.history_rounded,
                          color: AppColors.primary,
                        ),
                        title: const Text('سجل الطلبات السابقة'),
                        subtitle: Text(
                          '${state.historicalOrders.length} طلب مؤرشف (${stats.completedOrdersCount} مكتمل)',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: cubit,
                                child: const PharmacyOrderHistoryScreen(),
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, color: AppColors.surface),
                      ListTile(
                        leading: const Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primary,
                        ),
                        title: const Text('إدارة المخزون والنواقص'),
                        subtitle: Text(
                          '${stats.totalInventoryCount} صنف • ${stats.lowStockCount} نواقص',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          cubit.setWorkspaceTab(PharmacyWorkspaceTab.inventory);
                          onOpenInventory?.call();
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Language Switcher
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'لغة التطبيق',
                        style: AppTextStyles.labelLarge,
                      ),
                    ),
                    const LocaleSwitcher(),
                  ],
                ),

                const SizedBox(height: 20),

                // Sign Out
                AppOutlinedButton(
                  label: 'تسجيل الخروج',
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  onPressed: () async {
                    final confirmed = await DialogHelper.showConfirmation(
                      context,
                      title: 'تسجيل الخروج',
                      message: 'هل تريد تسجيل الخروج من حساب الصيدلية؟',
                    );
                    if (confirmed == true && context.mounted) {
                      await context.read<AuthCubit>().signOut();
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEditProfileSheet(
    BuildContext context,
    PharmacyDashboardCubit cubit,
    String initialName,
    String initialPhone,
    String initialAddress,
    String initialDeliveryTime,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: initialName);
    final phoneCtrl = TextEditingController(text: initialPhone);
    final addressCtrl = TextEditingController(text: initialAddress);
    final deliveryCtrl = TextEditingController(text: initialDeliveryTime);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXLarge),
        ),
      ),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تعديل بيانات الصيدلية',
                      style: AppTextStyles.headlineSmall.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم الصيدلية',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'الاسم مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'الهاتف مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(labelText: 'العنوان'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'العنوان مطلوب'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: deliveryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'وقت التوصيل المتوقع',
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'حفظ التغييرات',
                      onPressed: () async {
                        if (formKey.currentState?.validate() != true) return;
                        final ok = await cubit.updatePharmacyProfile(
                          name: nameCtrl.text,
                          phone: phoneCtrl.text,
                          address: addressCtrl.text,
                          deliveryTime: deliveryCtrl.text,
                        );
                        if (ok && sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    addressCtrl.dispose();
    deliveryCtrl.dispose();
  }
}
