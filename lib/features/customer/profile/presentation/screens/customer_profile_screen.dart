import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/buttons/app_buttons.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';
import 'package:depi_final_project/core/localization/app_locale_cubit.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authCubit = CustomerAuthHelper.maybeWatch(context);
    CustomerOrdersCubit? ordersCubit;
    try {
      ordersCubit = context.watch<CustomerOrdersCubit>();
    } catch (_) {
      ordersCubit = null;
    }

    final isAuthenticated = authCubit?.isAuthenticated ?? false;
    final name = authCubit?.currentUserName ?? l10n.guestCustomer;
    final email = authCubit?.currentEmail ?? '';
    final phone = authCubit?.currentUserPhone ?? '';
    final addressCount = ordersCubit?.state.savedAddresses.length ?? 0;
    final ordersCount = ordersCubit?.state.orders.length ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.account)),
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 3),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.surface,
                    child: Icon(
                      Icons.person_rounded,
                      size: 30,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAuthenticated ? name : l10n.unregisteredUser,
                          style: AppTextStyles.headlineSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        if (phone.isNotEmpty)
                          Text(
                            phone,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: const Color(0xFF475569),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(label: l10n.orders, value: '$ordersCount'),
                  _StatBox(label: l10n.savedAddresses, value: '$addressCount'),
                ],
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(child: Text(l10n.language)),
                DropdownButton<Locale>(
                  value: context.watch<AppLocaleCubit>().state,
                  items: [
                    DropdownMenuItem(
                      value: const Locale('ar'),
                      child: Text(l10n.arabic),
                    ),
                    DropdownMenuItem(
                      value: const Locale('en'),
                      child: Text(l10n.english),
                    ),
                  ],
                  onChanged: (locale) async {
                    if (locale == null) return;
                    try {
                      await context.read<AppLocaleCubit>().setLocale(locale);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isAuthenticated)
              AppOutlinedButton(
                label: l10n.signOut,
                icon: const Icon(Icons.logout_rounded, size: 18),
                onPressed: () => CustomerAuthHelper.confirmAndSignOut(context),
              )
            else
              AppOutlinedButton(
                label: l10n.signIn,
                icon: const Icon(Icons.login_rounded, size: 18),
                onPressed: () => CustomerAuthHelper.navigateToLogin(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.headlineSmall.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
