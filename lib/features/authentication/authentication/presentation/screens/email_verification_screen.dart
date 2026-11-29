import 'dart:async';

import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/snackbar_helper.dart';
import 'package:depi_final_project/core/widgets/buttons/app_buttons.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Shown after sign-up (or when an unverified user signs in).
/// Firebase sends a verification LINK to the Gmail address; the screen polls
/// in the background and continues automatically once the email is verified.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen>
    with WidgetsBindingObserver {
  static const int _resendCooldownSeconds = 60;

  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _cooldown = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => context.read<AuthCubit>().checkEmailVerified(silent: true),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user comes back from the mail app → check right away.
    if (state == AppLifecycleState.resumed) {
      context.read<AuthCubit>().checkEmailVerified(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _resend() {
    if (_cooldown > 0) return;
    context.read<AuthCubit>().resendVerificationEmail();
    setState(() => _cooldown = _resendCooldownSeconds);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _signOut() async {
    await context.read<AuthCubit>().signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = context.read<AuthCubit>().currentEmail ?? '';

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.info == AuthInfo.verificationSent) {
          SnackbarHelper.showSuccess(
            context,
            'تم إرسال رسالة التوثيق إلى بريدك',
          );
        }
        if (state.status == AuthStatus.failure && state.errorMessage != null) {
          SnackbarHelper.showError(context, state.errorMessage!);
        } else if (state.status == AuthStatus.success &&
            state.destination != null) {
          context.go(state.destination!.route);
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.pageMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthBrandBar(),
                  const SizedBox(height: AppDimensions.spacingSection),
                  const Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: AppColors.surface,
                      child: Icon(
                        Icons.mark_email_unread_outlined,
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingLarge),
                  const AuthTitle(
                    title: 'تحقق من بريدك الإلكتروني',
                    subtitle: 'أرسلنا رابط التوثيق إلى',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  Text(
                    'افتح الرسالة واضغط على رابط التوثيق، ثم ارجع للتطبيق وسنكمل تلقائياً. '
                    'إذا لم تجدها، راجع مجلد الرسائل غير المرغوب فيها (Spam).',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingXLarge),
                  PrimaryButton(
                    label: 'لقد وثّقت بريدي',
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    isLoading: state.isLoading,
                    onPressed: () =>
                        context.read<AuthCubit>().checkEmailVerified(),
                  ),
                  const SizedBox(height: AppDimensions.spacingSmall + 4),
                  AppOutlinedButton(
                    label: _cooldown > 0
                        ? 'إعادة الإرسال بعد $_cooldown ث'
                        : 'إعادة إرسال رسالة التوثيق',
                    icon: const Icon(Icons.refresh, size: 18),
                    onPressed: _cooldown > 0 || state.isLoading
                        ? null
                        : _resend,
                  ),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  TextButton(
                    onPressed: state.isLoading ? null : _signOut,
                    child: const Text('استخدام بريد آخر / تسجيل الخروج'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
