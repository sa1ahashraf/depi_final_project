import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:flutter/material.dart';

class PharmacyRejectionDialog extends StatefulWidget {
  final String orderCode;

  const PharmacyRejectionDialog({super.key, required this.orderCode});

  static Future<String?> show(
    BuildContext context, {
    required String orderCode,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => PharmacyRejectionDialog(orderCode: orderCode),
    );
  }

  @override
  State<PharmacyRejectionDialog> createState() =>
      _PharmacyRejectionDialogState();
}

class _PharmacyRejectionDialogState extends State<PharmacyRejectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  static const _quickReasons = [
    'الدواء غير متوفر حالياً',
    'الكمية المطلوبة غير متوفرة',
    'العنوان خارج نطاق التوصيل',
    'الصيدلية مشغولة حالياً',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('رفض الطلب ${widget.orderCode}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'اختر سبب الرفض أو اكتب سبباً واضحاً للعميل:',
                style: AppTextStyles.bodySmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickReasons.map((reason) {
                  return ActionChip(
                    label: Text(reason, style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border40),
                    onPressed: () {
                      _controller.text = reason;
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _controller,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'اكتب سبب رفض الطلب...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusDefault,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'يرجى إدخال سبب الرفض';
                  }
                  if (value.trim().length < 4) {
                    return 'اكتب سبباً أوضح للعميل';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('تراجع'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop(_controller.text.trim());
          },
          child: const Text('تأكيد الرفض'),
        ),
      ],
    );
  }
}
