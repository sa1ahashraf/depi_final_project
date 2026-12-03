import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/core/widgets/dialogs/app_dialogs.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/customer/cart/data/services/paymob_service.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_state.dart';
import 'package:depi_final_project/features/customer/cart/presentation/widgets/cart_pharmacy_group_card.dart';
import 'package:depi_final_project/features/customer/cart/presentation/widgets/checkout_summary_card.dart';
import 'package:depi_final_project/features/customer/cart/presentation/widgets/delivery_address_section.dart';
import 'package:depi_final_project/features/customer/cart/presentation/widgets/payment_gateway_sheet.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_state.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/order_tracking_screen.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class CustomerCartScreen extends StatefulWidget {
  static const double defaultDeliveryFeePerPharmacy = 15.0;

  final PaymobService? paymentService;

  const CustomerCartScreen({super.key, this.paymentService});

  @override
  State<CustomerCartScreen> createState() => _CustomerCartScreenState();
}

class _CustomerCartScreenState extends State<CustomerCartScreen> {
  String _selectedPaymentMethod = CheckoutSummaryCard.paymentOptions.first;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authCubit = CustomerAuthHelper.maybeRead(context);
      if (authCubit == null || !authCubit.isAuthenticated) return;

      if (authCubit.currentUser == null) {
        authCubit.refreshCurrentUserProfile();
      }
      final uid = authCubit.currentUserId;
      if (uid != null) {
        try {
          final ordersCubit = context.read<CustomerOrdersCubit>();
          if (ordersCubit.repository.currentCustomerId != uid) {
            ordersCubit.syncWithCustomer(uid);
          }
        } catch (_) {}
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authCubit = CustomerAuthHelper.maybeWatch(context);
    final requiresAuth = authCubit != null && !authCubit.isAuthenticated;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 1),
      appBar: AppBar(
        title: Text(l10n.cartTitle),
        actions: [
          BlocBuilder<CustomerCartCubit, CustomerCartState>(
            builder: (context, cartState) {
              if (cartState.isEmpty) return const SizedBox.shrink();
              return IconButton(
                onPressed: () async {
                  final confirmed = await DialogHelper.showConfirmation(
                    context,
                    title: 'إفراغ السلة',
                    message: 'هل تريد حذف جميع الأدوية من سلة المشتريات؟',
                  );
                  if (confirmed == true && context.mounted) {
                    context.read<CustomerCartCubit>().clearCart();
                  }
                },
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'إفراغ السلة',
              );
            },
          ),
          IconButton(
            onPressed: () {
              if (!CustomerAuthHelper.ensureAuthenticated(
                context,
                message: 'يرجى تسجيل الدخول لعرض طلباتك',
              )) {
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CustomerOrdersScreen(),
                ),
              );
            },
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'طلباتي',
          ),
        ],
      ),
      body: BlocConsumer<CustomerCartCubit, CustomerCartState>(
        listener: (context, cartState) {
          final error = cartState.priceRefreshError;
          final persistenceError = cartState.cartPersistenceError;
          if (error != null) {
            AppFeedback.showSnackBar(
              context,
              error,
              type: FeedbackType.error,
            );
          } else if (persistenceError != null) {
            AppFeedback.showSnackBar(
              context,
              persistenceError,
              type: FeedbackType.error,
            );
          }
        },
        builder: (context, cartState) {
          if (cartState.isEmpty) {
            return _EmptyCartView(
              onBrowsePressed: () => Navigator.of(context).maybePop(),
              onOrdersPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CustomerOrdersScreen(),
                ),
              ),
            );
          }

          final groups = cartState.pharmacyGroups;
          final selectedGroups = groups.where((g) => g.isSelected).toList();
          final selectedCount = selectedGroups.length;
          final totalWithDelivery =
              cartState.selectedTotal +
              (selectedCount * CustomerCartScreen.defaultDeliveryFeePerPharmacy);

          return BlocConsumer<CustomerOrdersCubit, CustomerOrdersState>(
            listener: (context, ordersState) {
              if (ordersState.status == CustomerOrdersStatus.error &&
                  ordersState.errorMessage != null) {
                AppFeedback.showSnackBar(
                  context,
                  ordersState.errorMessage!,
                  type: FeedbackType.error,
                );
              }
            },
            builder: (context, ordersState) {
              final isSubmitting =
                  _isSubmitting ||
                  ordersState.status == CustomerOrdersStatus.submitting;

              return Column(
                children: [
                if (cartState.hasUnavailableSelectedItems)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Text(
                      l10n.selectedItemUnavailable,
                      style: TextStyle(
                        color: Color(0xFF9A3412),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Selection control bar
                          if (groups.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'تم تحديد $selectedCount من ${groups.length} صيدليات للشراء',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: const Color(0xFF475569),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      final cubit =
                                          context.read<CustomerCartCubit>();
                                      if (cartState.isAllSelected) {
                                        cubit.deselectAllPharmacies();
                                      } else {
                                        cubit.selectAllPharmacies();
                                      }
                                    },
                                    icon: Icon(
                                      cartState.isAllSelected
                                          ? Icons.check_box
                                          : Icons.check_box_outline_blank,
                                      size: 18,
                                    ),
                                    label: Text(
                                      cartState.isAllSelected
                                          ? 'إلغاء تحديد الكل'
                                          : 'تحديد الكل',
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Pharmacy Groups
                          ...groups.map((group) {
                            return CartPharmacyGroupCard(
                              group: group,
                              deliveryFee:
                                  CustomerCartScreen.defaultDeliveryFeePerPharmacy,
                              onToggleSelect: () => context
                                  .read<CustomerCartCubit>()
                                  .togglePharmacySelection(group.pharmacyId),
                              onSelectOnly: () => context
                                  .read<CustomerCartCubit>()
                                  .selectOnlyPharmacy(group.pharmacyId),
                              onIncrement: (cartItem) => context
                                  .read<CustomerCartCubit>()
                                  .incrementQuantity(
                                    '${cartItem.effectivePharmacyId}_${cartItem.item.id}',
                                  ),
                              onDecrement: (cartItem) => context
                                  .read<CustomerCartCubit>()
                                  .decrementQuantity(
                                    '${cartItem.effectivePharmacyId}_${cartItem.item.id}',
                                  ),
                              onRemoveItem: (cartItem) => context
                                  .read<CustomerCartCubit>()
                                  .removeFromCart(
                                    '${cartItem.effectivePharmacyId}_${cartItem.item.id}',
                                  ),
                            );
                          }),

                          const SizedBox(height: 6),

                          // Authenticated Customer Info / Sign-in Banner
                          if (requiresAuth) ...[
                            _AuthRequiredCartCard(
                              onLoginPressed: () =>
                                  CustomerAuthHelper.navigateToLogin(context),
                            ),
                            const SizedBox(height: 12),
                          ] else if (authCubit != null &&
                              authCubit.isAuthenticated) ...[
                            _AuthenticatedCustomerCard(
                              name: authCubit.currentUserName,
                              email: authCubit.currentEmail,
                              phone: authCubit.currentUserPhone,
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Delivery Address Section
                          DeliveryAddressSection(
                            savedAddresses: ordersState.savedAddresses,
                            selectedAddress: ordersState.selectedAddress,
                            defaultPhone: authCubit?.currentUserPhone,
                            onSelectAddress: (addr) => context
                                .read<CustomerOrdersCubit>()
                                .selectAddress(addr),
                            onAddAddress: ({
                              required label,
                              required addressLine,
                              required phone,
                            }) async {
                              await context
                                  .read<CustomerOrdersCubit>()
                                  .addOrUpdateAddress(
                                    label: label,
                                    addressLine: addressLine,
                                    phone: phone,
                                  );
                            },
                          ),

                          const SizedBox(height: 14),

                          // Summary & Payment Card
                          CheckoutSummaryCard(
                            itemsSubtotal: cartState.selectedTotal,
                            deliveryFeePerPharmacy:
                                CustomerCartScreen.defaultDeliveryFeePerPharmacy,
                            selectedPharmacyCount: selectedCount,
                            selectedPaymentMethod: _selectedPaymentMethod,
                            onPaymentMethodChanged: (method) => setState(
                              () => _selectedPaymentMethod = method,
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Sticky Checkout Action Bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: PrimaryButton(
                        isLoading: isSubmitting,
                        icon: Icon(
                          requiresAuth
                              ? Icons.login_rounded
                              : Icons.check_circle_outline,
                          size: 20,
                        ),
                        label: requiresAuth
                            ? 'سجّل الدخول لإتمام الطلب'
                            : selectedCount == 0
                            ? 'يرجى تحديد صيدلية واحدة على الأقل'
                            : l10n.checkoutTotal(
                                '${totalWithDelivery.toStringAsFixed(2)} ${l10n.currency}',
                              ),
                        onPressed: !requiresAuth &&
                                (selectedCount == 0 ||
                                    cartState.hasUnavailableSelectedItems)
                            ? null
                            : () => _submitOrders(context),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _submitOrders(BuildContext context) async {
    if (_isSubmitting) return;
    if (!CustomerAuthHelper.ensureAuthenticated(
      context,
      message: 'يرجى تسجيل الدخول أولاً لإتمام الطلب',
    )) {
      return;
    }

    final authCubit = CustomerAuthHelper.maybeRead(context);
    final ordersCubit = context.read<CustomerOrdersCubit>();
    if (authCubit?.currentUserId != null) {
      ordersCubit.repository.setAuthenticatedCustomerId(
        authCubit!.currentUserId,
      );
    }
    final cartCubit = context.read<CustomerCartCubit>();
    if (cartCubit.state.hasUnavailableSelectedItems) {
      AppFeedback.showSnackBar(
        context,
        'تعذر تأكيد الطلب لأن توفر أو سعر أحد الأصناف المحددة غير مؤكد.',
        type: FeedbackType.error,
      );
      return;
    }
    final groups = cartCubit.state.pharmacyGroups
        .where((g) => g.isSelected)
        .toList();

    if (groups.isEmpty) return;

    if (ordersCubit.state.selectedAddressMap == null) {
      AppFeedback.showSnackBar(
        context,
        'يرجى اختيار أو إضافة عنوان التوصيل أولاً.',
        type: FeedbackType.error,
      );
      return;
    }

    final totalWithDelivery =
        cartCubit.state.selectedTotal +
        (groups.length * CustomerCartScreen.defaultDeliveryFeePerPharmacy);
    final methodCode =
        PaymentGatewaySheet.methodCodeForLabel(_selectedPaymentMethod);

    final paymentService = widget.paymentService ?? PaymobService();
    final paymentItems = groups
        .expand(
          (group) => group.items.map(
            (cartItem) => <String, Object?>{
              'inventoryId': cartItem.item.id,
              'medicineId': cartItem.item.medicineId,
              'pharmacyId': group.pharmacyId,
              'quantity': cartItem.quantity,
            },
          ),
        )
        .toList(growable: false);
    final deliveryAddress = Map<String, Object?>.from(
      ordersCubit.state.selectedAddressMap!,
    );

    setState(() => _isSubmitting = true);
    try {
      List<String> orderIds;
      if (methodCode == 'cash_on_delivery') {
        orderIds = await paymentService.createCashOnDeliveryOrders(
          expectedAmountCents: (totalWithDelivery * 100).round(),
          items: paymentItems,
          deliveryAddress: deliveryAddress,
        );
      } else {
        final verification = await PaymentGatewaySheet.show(
          context,
          paymentOptionLabel: _selectedPaymentMethod,
          amount: totalWithDelivery,
          defaultPhone: authCubit?.currentUserPhone,
          items: paymentItems,
          deliveryAddress: deliveryAddress,
          paymentService: paymentService,
        );
        if (!context.mounted) return;
        if (verification == null || !verification.isPaid) {
          AppFeedback.showSnackBar(
            context,
            'لم يؤكد الخادم الدفع، لم يتم إنشاء الطلب',
            type: FeedbackType.error,
          );
          return;
        }
        orderIds = verification.orderIds;
      }

      if (orderIds.isEmpty) return;
      for (final group in groups) {
        cartCubit.clearPharmacy(group.pharmacyId);
      }

      if (!context.mounted) return;

      await _showOrderSuccessAndNavigate(context, orderIds);
    } on Exception catch (error) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          'تعذر إتمام الطلب: $error',
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showOrderSuccessAndNavigate(
    BuildContext context,
    List<String> orderIds,
  ) async {
    final count = orderIds.length;
    AppFeedback.showSnackBar(
      context,
      count == 1
          ? 'تم إرسال طلبك بنجاح! يمكنك متابعة حالته الآن'
          : 'تم إرسال $count طلبات للصيدليات المحددة بنجاح!',
      type: FeedbackType.success,
    );

    if (count == 1) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(orderId: orderIds.first),
        ),
      );
    } else {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const CustomerOrdersScreen(),
        ),
      );
    }
  }
}

class _EmptyCartView extends StatelessWidget {
  final VoidCallback onBrowsePressed;
  final VoidCallback onOrdersPressed;

  const _EmptyCartView({
    required this.onBrowsePressed,
    required this.onOrdersPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 42,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'سلة المشتريات فارغة حالياً',
              style: AppTextStyles.headlineSmall.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ابحث عن الأدوية في الصيدليات القريبة وأضفها للسلة لإتمام طلبك بسهولة.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'تصفح الصيدليات والأدوية',
              icon: const Icon(Icons.local_pharmacy_outlined, size: 18),
              onPressed: onBrowsePressed,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onOrdersPressed,
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('متابعة طلباتي السابقة'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthenticatedCustomerCard extends StatelessWidget {
  final String? name;
  final String? email;
  final String? phone;

  const _AuthenticatedCustomerCard({
    this.name,
    this.email,
    this.phone,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = (name != null && name!.isNotEmpty)
        ? name!
        : (email ?? 'عميل مساعد');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'صاحب الطلب: $displayName',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (email != null && email!.isNotEmpty)
                  Text(
                    email!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (phone != null && phone!.isNotEmpty)
                  Text(
                    'هاتف الحساب: $phone',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF475569),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF10B981).withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user_outlined, size: 13, color: Color(0xFF10B981)),
                SizedBox(width: 4),
                Text(
                  'حساب موثق',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF047857),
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

class _AuthRequiredCartCard extends StatelessWidget {
  final VoidCallback onLoginPressed;

  const _AuthRequiredCartCard({required this.onLoginPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning15,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded, color: AppColors.warning),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'يجب تسجيل الدخول لحفظ عنوان التوصيل وإتمام الطلب.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onLoginPressed,
            child: const Text('تسجيل الدخول'),
          ),
        ],
      ),
    );
  }
}
