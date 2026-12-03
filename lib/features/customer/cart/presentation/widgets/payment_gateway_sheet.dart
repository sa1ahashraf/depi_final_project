import 'dart:async';

import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/utils/validators.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/core/widgets/inputs/app_text_fields.dart';
import 'package:depi_final_project/features/customer/cart/data/services/paymob_service.dart';
import 'package:flutter/material.dart';

class PaymentVerificationResult {
  final bool isPaid;
  final String paymentMethod;
  final String paymentStatus;
  final String? transactionId;
  final List<String> orderIds;
  final DateTime? paidAt;

  const PaymentVerificationResult({
    required this.isPaid,
    required this.paymentMethod,
    required this.paymentStatus,
    this.transactionId,
    this.orderIds = const [],
    this.paidAt,
  });
}

class PaymentGatewaySheet extends StatefulWidget {
  final String paymentOptionLabel;
  final double amount;
  final String? defaultPhone;
  final List<Map<String, Object?>> items;
  final Map<String, Object?> deliveryAddress;
  final PaymobService? paymentService;

  const PaymentGatewaySheet({
    super.key,
    required this.paymentOptionLabel,
    required this.amount,
    required this.items,
    required this.deliveryAddress,
    this.defaultPhone,
    this.paymentService,
  });

  static String methodCodeForLabel(String label) {
    if (label.contains('بطاقة بنكية') || label.contains('Card')) {
      return 'paymob_card';
    }
    if (label.contains('محفظة إلكترونية') ||
        label.contains('فودافون') ||
        label.contains('Vodafone')) {
      return 'paymob_wallet';
    }
    return 'cash_on_delivery';
  }

  static Future<PaymentVerificationResult?> show(
    BuildContext context, {
    required String paymentOptionLabel,
    required double amount,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
    String? defaultPhone,
    PaymobService? paymentService,
  }) {
    return showModalBottomSheet<PaymentVerificationResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PaymentGatewaySheet(
        paymentOptionLabel: paymentOptionLabel,
        amount: amount,
        items: items,
        deliveryAddress: deliveryAddress,
        defaultPhone: defaultPhone,
        paymentService: paymentService,
      ),
    );
  }

  @override
  State<PaymentGatewaySheet> createState() => _PaymentGatewaySheetState();
}

class _PaymentGatewaySheetState extends State<PaymentGatewaySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController;
  late final PaymobService _paymentService;
  StreamSubscription<PaymobPaymentStatus>? _paymentSubscription;
  bool _isProcessing = false;
  String? _errorMessage;
  double? _verifiedAmount;

  String get _methodCode =>
      PaymentGatewaySheet.methodCodeForLabel(widget.paymentOptionLabel);

  bool get _isCard => _methodCode == 'paymob_card';

  String get _gatewayTitle =>
      _isCard ? 'الدفع بالبطاقة عبر Paymob' : 'الدفع بالمحفظة عبر Paymob';

  @override
  void initState() {
    super.initState();
    _paymentService = widget.paymentService ?? PaymobService();
    _phoneController = TextEditingController(text: widget.defaultPhone ?? '');
  }

  @override
  void dispose() {
    unawaited(_paymentSubscription?.cancel());
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _startPayment() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final session = await _paymentService.createPaymentIntention(
        paymentMethodCode: _methodCode,
        customerPhone: _phoneController.text.trim(),
        expectedAmountCents: (widget.amount * 100).round(),
        items: widget.items,
        deliveryAddress: widget.deliveryAddress,
      );
      if (!mounted) return;
      setState(() => _verifiedAmount = session.amountCents / 100);
      _paymentSubscription = _paymentService
          .watchPaymentSession(session.sessionId)
          .listen(_handlePaymentStatus, onError: _handlePaymentError);
      final opened = await _paymentService.openCheckout(session.checkoutUrl);
      if (!opened && mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = 'تعذر فتح صفحة Paymob. حاول مرة أخرى.';
        });
        await _paymentSubscription?.cancel();
        _paymentSubscription = null;
      }
    } on Exception catch (error) {
      await _paymentSubscription?.cancel();
      _paymentSubscription = null;
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'تعذر بدء الدفع: $error';
      });
    }
  }

  void _handlePaymentStatus(PaymobPaymentStatus payment) {
    if (!mounted) return;
    if (payment.status == 'paid' && payment.orderIds.isNotEmpty) {
      Navigator.of(context).pop(
        PaymentVerificationResult(
          isPaid: true,
          paymentMethod: _methodCode,
          paymentStatus: 'paid',
          transactionId: payment.transactionId,
          orderIds: payment.orderIds,
          paidAt: DateTime.now(),
        ),
      );
      return;
    }
    if (payment.status == 'failed') {
      setState(() {
        _isProcessing = false;
        _errorMessage = 'لم يؤكد Paymob إتمام الدفع. لم يتم إنشاء الطلب.';
      });
      unawaited(_paymentSubscription?.cancel());
      _paymentSubscription = null;
    }
  }

  void _handlePaymentError(Object error) {
    if (!mounted) return;
    unawaited(_paymentSubscription?.cancel());
    _paymentSubscription = null;
    setState(() {
      _isProcessing = false;
      _errorMessage = 'تعذر التحقق من حالة الدفع: $error';
    });
  }

  @override
  Widget build(BuildContext context) {
    final amount = _verifiedAmount ?? widget.amount;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _gatewayTitle,
                      style: AppTextStyles.headlineSmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: const Text(
                            'المبلغ المستحق',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            context.formatEgp(amount),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isCard
                          ? 'ستُدخل بيانات البطاقة داخل صفحة Paymob الآمنة فقط. التطبيق لا يطلب رقم البطاقة أو الرقم السري ولا يخزنهما.'
                          : 'أكمل الدفع داخل صفحة Paymob واختر Vodafone Cash أو المحفظة المتاحة. لا تدخل الرقم السري أو رمز OTP في التطبيق.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppPhoneField(
                controller: _phoneController,
                validator: AppValidators.egyptianPhone,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 13),
                ),
              ],
              if (_isProcessing) ...[
                const SizedBox(height: 14),
                const Text(
                  'أكمل الدفع في صفحة Paymob. سيُنشأ الطلب فقط بعد تأكيد الدفع من الخادم.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                isLoading: _isProcessing,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: _isProcessing
                    ? 'بانتظار تأكيد Paymob'
                    : 'المتابعة إلى Paymob (${context.formatEgp(amount)})',
                onPressed: _isProcessing ? null : _startPayment,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('إلغاء وعدم إنشاء الطلب'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
