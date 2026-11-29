import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/snackbar_helper.dart';
import 'package:depi_final_project/core/widgets/buttons/app_buttons.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Pharmacy accounts are reviewed (licence check) before they can operate.
class PharmacyPendingScreen extends StatefulWidget {
  const PharmacyPendingScreen({super.key});

  @override
  State<PharmacyPendingScreen> createState() => _PharmacyPendingScreenState();
}

class _PharmacyPendingScreenState extends State<PharmacyPendingScreen> {
  late Future<PharmacyApprovalInfo> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AuthCubit>().fetchPharmacyApproval();
  }

  Future<void> _signOut() async {
    await context.read<AuthCubit>().signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure && state.errorMessage != null) {
          SnackbarHelper.showError(context, state.errorMessage!);
        } else if (state.status == AuthStatus.success &&
            state.destination == AuthDestination.pharmacyHome) {
          context.go(AppRoutes.pharmacyHome);
        } else if (state.status == AuthStatus.success) {
          // Still pending / rejected → reload the status shown on screen.
          setState(
            () => _future = context.read<AuthCubit>().fetchPharmacyApproval(),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.pageMargin),
              child: FutureBuilder<PharmacyApprovalInfo>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const AppLoadingIndicator();
                  }
                  if (snapshot.hasError) {
                    return AppErrorWidget(
                      message: 'تعذر تحميل حالة الطلب',
                      onRetry: () => setState(
                        () => _future = context
                            .read<AuthCubit>()
                            .fetchPharmacyApproval(),
                      ),
                    );
                  }

                  final info = snapshot.data!;
                  final rejected = info.status == PharmacyStatus.rejected;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthBrandBar(),
                      const Spacer(),
                      Center(
                        child: CircleAvatar(
                          radius: 42,
                          backgroundColor: rejected
                              ? AppColors.error.withValues(alpha: 0.12)
                              : AppColors.warning15,
                          child: Icon(
                            rejected
                                ? Icons.cancel_outlined
                                : Icons.hourglass_top_rounded,
                            size: 42,
                            color: rejected
                                ? AppColors.error
                                : AppColors.warning,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingLarge),
                      AuthTitle(
                        title: rejected
                            ? 'تم رفض طلب التسجيل'
                            : 'طلبك قيد المراجعة',
                        subtitle: rejected
                            ? (info.rejectionReason?.isNotEmpty == true
                                  ? 'السبب: ${info.rejectionReason}'
                                  : 'تواصل مع الدعم لمعرفة السبب وإعادة التقديم')
                            : 'نراجع ترخيص مزاولة المهنة الخاص بصيدليتك، وسنفعّل حسابك فور الموافقة.',
                      ),
                      const Spacer(),
                      if (!rejected) ...[
                        PrimaryButton(
                          label: 'تحديث الحالة',
                          icon: const Icon(Icons.refresh, size: 18),
                          isLoading: state.isLoading,
                          onPressed: () => context
                              .read<AuthCubit>()
                              .refreshPharmacyApproval(),
                        ),
                        const SizedBox(height: AppDimensions.spacingSmall + 4),
                      ],
                      AppOutlinedButton(
                        label: 'تسجيل الخروج',
                        icon: const Icon(Icons.logout, size: 18),
                        onPressed: state.isLoading ? null : _signOut,
                      ),
                      const SizedBox(height: AppDimensions.spacingMedium),
                      Text(
                        'جميع الصيدليات تخضع لمراجعة ترخيص نقابة الصيادلة ووزارة الصحة',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
