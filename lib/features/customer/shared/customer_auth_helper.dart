import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/widgets/dialogs/app_dialogs.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';

/// Helpers to safely integrate [AuthCubit] into customer-facing screens
/// while remaining resilient in isolated widget tests that omit [AuthCubit].
abstract final class CustomerAuthHelper {
  static AuthCubit? maybeRead(BuildContext context) {
    try {
      return context.read<AuthCubit>();
    } catch (_) {
      return null;
    }
  }

  static AuthCubit? maybeWatch(BuildContext context) {
    try {
      return context.watch<AuthCubit>();
    } catch (_) {
      return null;
    }
  }

  /// Returns `true` when either the user is signed in OR no [AuthCubit] is
  /// mounted in the widget tree (e.g. standalone widget tests).
  /// Otherwise prompts the user and routes to [AppRoutes.login].
  static bool ensureAuthenticated(
    BuildContext context, {
    String message = 'يرجى تسجيل الدخول للمتابعة',
  }) {
    final authCubit = maybeRead(context);
    if (authCubit == null || authCubit.isAuthenticated) {
      return true;
    }

    AppFeedback.showSnackBar(
      context,
      message,
      type: FeedbackType.error,
    );
    navigateToLogin(context);
    return false;
  }

  static void navigateToLogin(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.login);
    }
  }

  static Future<void> confirmAndSignOut(BuildContext context) async {
    final authCubit = maybeRead(context);
    if (authCubit == null) return;

    CustomerCartCubit? cartCubit;
    try {
      cartCubit = context.read<CustomerCartCubit>();
    } catch (_) {}

    CustomerOrdersCubit? ordersCubit;
    try {
      ordersCubit = context.read<CustomerOrdersCubit>();
    } catch (_) {}

    final router = GoRouter.maybeOf(context);

    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: 'تسجيل الخروج',
      message: 'هل تريد تسجيل الخروج من حسابك الحالي؟',
    );
    if (confirmed != true) return;

    cartCubit?.clearCart();
    await authCubit.signOut();
    router?.go(AppRoutes.login);
    if (ordersCubit != null && !ordersCubit.isClosed) {
      ordersCubit.syncWithCustomer(null);
    }
  }
}
