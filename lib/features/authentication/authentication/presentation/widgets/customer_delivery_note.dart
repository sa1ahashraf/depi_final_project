import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

class CustomerDeliveryNote extends StatelessWidget {
  const CustomerDeliveryNote({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.success15,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.success30),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: textTheme.bodySmall,
                children: [
                  TextSpan(
                    text: 'ملاحظة للمريض: ',
                    style: textTheme.labelMedium,
                  ),
                  const TextSpan(
                    text:
                        'يمكنك تحديد عنوان التوصيل التفصيلي لاحقاً أثناء الطلب من داخل التطبيق أو من صفحة حسابك.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
