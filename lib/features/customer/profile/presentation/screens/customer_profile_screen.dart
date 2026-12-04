import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_state.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/order_tracking_screen.dart';
import 'package:depi_final_project/features/customer/profile/data/repositories/customer_profile_repository.dart';
import 'package:depi_final_project/features/customer/profile/domain/models/customer_profile.dart';
import 'package:depi_final_project/features/customer/profile/presentation/cubit/profile_cubit.dart';
import 'package:depi_final_project/features/customer/profile/presentation/cubit/profile_state.dart';
import 'package:depi_final_project/features/customer/profile/presentation/widgets/profile_order_preview_card.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ProfileCubit(repository: CustomerProfileRepository())..loadProfile(),
      child: const _CustomerProfileView(),
    );
  }
}

class _CustomerProfileView extends StatefulWidget {
  const _CustomerProfileView();

  @override
  State<_CustomerProfileView> createState() => _CustomerProfileViewState();
}

class _CustomerProfileViewState extends State<_CustomerProfileView> {
  final TextEditingController _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) =>
          current.status == ProfileStatus.loaded &&
          current.profile != null &&
          previous.profile?.phone != current.profile?.phone,
      listener: (context, state) {
        _phoneController.text = state.profile!.phone;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          toolbarHeight: 76,
          automaticallyImplyLeading: false,
          leadingWidth: 48,
          leading: const Padding(
            padding: EdgeInsetsDirectional.only(start: 10),
            child: CircleAvatar(
              backgroundColor: Color(0xFFE5F3F0),
              child: Icon(Icons.person_rounded, color: AppColors.primary),
            ),
          ),
          titleSpacing: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.profileTitle,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                l10n.profileSubtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.secondary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => CustomerAuthHelper.confirmAndSignOut(context),
              icon: const Icon(Icons.logout_rounded, size: 16),
              label: Text(l10n.signOut),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                textStyle: AppTextStyles.bodySmall,
              ),
            ),
          ],
        ),
        bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 0),
        body: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, profileState) {
            final profile = profileState.profile;
            if (profile == null && profileState.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            if (profile == null) {
              return _ProfileLoadFailure(
                message: _errorMessage(l10n, profileState.error),
                onRetry: context.read<ProfileCubit>().loadProfile,
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              children: [
                if (profileState.error != null)
                  _InlineError(
                    message: _errorMessage(l10n, profileState.error),
                  ),
                _CustomerInformationCard(
                  profile: profile,
                  onEdit: profile.profileDocumentExists
                      ? () => _showEditProfileDialog(profile)
                      : null,
                ),
                const SizedBox(height: 15),
                _SectionHeading(
                  title: l10n.previousOrders,
                  subtitle: l10n.orderHistoryTitle,
                  icon: Icons.receipt_long_rounded,
                  actionLabel: l10n.viewAllOrders,
                  onAction: () => context.push(AppRoutes.customerOrders),
                ),
                const SizedBox(height: 9),
                _RecentOrders(
                  onOrderTap: _openOrder,
                  onRetry: () =>
                      context.read<CustomerOrdersCubit>().loadInitialData(),
                ),
                const SizedBox(height: 15),
                _SectionHeading(
                  title: l10n.accountSecurity,
                  subtitle: l10n.securitySubtitle,
                  icon: Icons.shield_outlined,
                ),
                const SizedBox(height: 9),
                _AccountSecurityCard(
                  profile: profile,
                  phoneController: _phoneController,
                  saving: profileState.isSaving,
                  onSavePhone: () => _savePhone(profile),
                  onChangePassword: _showChangePasswordDialog,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _savePhone(CustomerProfile profile) async {
    final l10n = AppLocalizations.of(context)!;
    final success = await context.read<ProfileCubit>().updateProfile(
      name: profile.name,
      phone: _phoneController.text,
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      success
          ? l10n.profileSaved
          : _errorMessage(l10n, context.read<ProfileCubit>().state.error),
      type: success ? FeedbackType.success : FeedbackType.error,
    );
  }

  Future<void> _showEditProfileDialog(CustomerProfile profile) async {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: profile.name);
    final phoneController = TextEditingController(text: profile.phone);
    String? errorMessage;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.editProfile),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: l10n.profileFullName),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  decoration: InputDecoration(labelText: l10n.phoneNumber),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(l10n.back),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        errorMessage = null;
                      });
                      final success = await context
                          .read<ProfileCubit>()
                          .updateProfile(
                            name: nameController.text,
                            phone: phoneController.text,
                          );
                      if (!dialogContext.mounted) return;
                      if (success) {
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        AppFeedback.showSnackBar(
                          context,
                          l10n.profileSaved,
                          type: FeedbackType.success,
                        );
                      } else {
                        setDialogState(() {
                          saving = false;
                          errorMessage = _errorMessage(
                            l10n,
                            context.read<ProfileCubit>().state.error,
                          );
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.saveChanges),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    phoneController.dispose();
  }

  Future<void> _showChangePasswordDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    String? errorMessage;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.changePassword),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l10n.currentPassword),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l10n.newPassword),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.confirmNewPassword,
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: Text(l10n.back),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final newPassword = newPasswordController.text;
                      if (newPassword.length < 6) {
                        setDialogState(
                          () => errorMessage = l10n.passwordTooShort,
                        );
                        return;
                      }
                      if (newPassword != confirmPasswordController.text) {
                        setDialogState(
                          () => errorMessage = l10n.passwordMismatch,
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        errorMessage = null;
                      });
                      final success = await context
                          .read<ProfileCubit>()
                          .changePassword(
                            currentPassword: currentPasswordController.text,
                            newPassword: newPassword,
                          );
                      if (!dialogContext.mounted) return;
                      if (success) {
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        AppFeedback.showSnackBar(
                          context,
                          l10n.passwordChanged,
                          type: FeedbackType.success,
                        );
                      } else {
                        setDialogState(() {
                          saving = false;
                          errorMessage = _errorMessage(
                            l10n,
                            context.read<ProfileCubit>().state.error,
                          );
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.saveChanges),
            ),
          ],
        ),
      ),
    );
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
  }

  void _openOrder(OrderModel order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderTrackingScreen(orderId: order.id, initialOrder: order),
      ),
    );
  }
}

class _CustomerInformationCard extends StatelessWidget {
  const _CustomerInformationCard({required this.profile, required this.onEdit});

  final CustomerProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE5ECEB)),
      ),
      child: Row(
        children: [
          _CustomerAvatar(photoUrl: profile.photoUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile.name.isEmpty
                            ? l10n.profileFullName
                            : profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onEdit,
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.editProfile,
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                if (profile.emailVerified)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8EFEA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.emailVerified,
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (profile.email.isNotEmpty)
                  Text(
                    profile.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF52615F),
                    ),
                    textDirection: TextDirection.ltr,
                  ),
                if (profile.createdAt != null)
                  Text(
                    l10n.memberSince(_formatDate(profile.createdAt!)),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF64748B),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    return CircleAvatar(
      radius: 28,
      backgroundColor: const Color(0xFFE5F3F0),
      child: url == null || url.isEmpty
          ? const Icon(Icons.person_rounded, color: AppColors.primary, size: 29)
          : ClipOval(
              child: Image.network(
                url,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_rounded,
                  color: AppColors.primary,
                  size: 29,
                ),
              ),
            ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F3F0),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.headlineSmall.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFF64748B),
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({required this.onOrderTap, required this.onRetry});

  final ValueChanged<OrderModel> onOrderTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<CustomerOrdersCubit, CustomerOrdersState>(
      builder: (context, state) {
        if (state.orders.isEmpty &&
            (state.status == CustomerOrdersStatus.initial ||
                state.status == CustomerOrdersStatus.loading)) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (state.orders.isEmpty &&
            state.status == CustomerOrdersStatus.error) {
          return _MessageCard(
            message: l10n.ordersLoadFailed,
            actionLabel: l10n.retry,
            onAction: onRetry,
          );
        }
        if (state.orders.isEmpty) {
          return _MessageCard(message: l10n.noPreviousOrders);
        }

        return Column(
          children: state.orders
              .take(2)
              .map(
                (order) => ProfileOrderPreviewCard(
                  order: order,
                  onTap: () => onOrderTap(order),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _AccountSecurityCard extends StatelessWidget {
  const _AccountSecurityCard({
    required this.profile,
    required this.phoneController,
    required this.saving,
    required this.onSavePhone,
    required this.onChangePassword,
  });

  final CustomerProfile profile;
  final TextEditingController phoneController;
  final bool saving;
  final VoidCallback onSavePhone;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE5ECEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.emailAddress,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            enabled: false,
            initialValue: profile.email,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: const Icon(Icons.email_outlined, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.phoneNumber,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (profile.profileDocumentExists)
                Text(
                  l10n.editProfile,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: phoneController,
            enabled: !saving && profile.profileDocumentExists,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: const Icon(Icons.phone_outlined, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              suffixIcon: IconButton(
                onPressed: saving || !profile.profileDocumentExists
                    ? null
                    : onSavePhone,
                tooltip: l10n.saveChanges,
                icon: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
              ),
            ),
          ),
          if (!profile.profileDocumentExists) ...[
            const SizedBox(height: 7),
            Text(
              l10n.profileMissing,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ],
          const SizedBox(height: 13),
          OutlinedButton(
            onPressed: saving || !profile.profileDocumentExists
                ? null
                : onChangePassword,
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: Color(0xFFE0E8E7)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18),
                const SizedBox(width: 8),
                Text(l10n.changePassword),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, size: 19),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5ECEB)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 6),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        message,
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
      ),
    );
  }
}

class _ProfileLoadFailure extends StatelessWidget {
  const _ProfileLoadFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_off_outlined,
              color: AppColors.secondary,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}

String _errorMessage(AppLocalizations l10n, Object? error) {
  if (error is CustomerProfileException) {
    return switch (error.code) {
      'unauthenticated' => l10n.profileGenericError,
      'missing-profile' => l10n.profileMissing,
      'invalid-name' => l10n.nameRequired,
      'invalid-phone' => l10n.phoneInvalid,
      'password-provider-unavailable' => l10n.passwordProviderUnavailable,
      'weak-password' => l10n.weakPassword,
      _ => l10n.profileGenericError,
    };
  }
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'wrong-password' || 'invalid-credential' => l10n.invalidCurrentPassword,
      'requires-recent-login' => l10n.reauthenticationRequired,
      'weak-password' => l10n.weakPassword,
      'network-request-failed' => l10n.profileNetworkError,
      _ => l10n.profileGenericError,
    };
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' || 'network-request-failed' => l10n.profileNetworkError,
      _ => l10n.profileGenericError,
    };
  }
  return l10n.profileGenericError;
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
