import 'package:depi_final_project/core/constants/app_constants.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:flutter/material.dart';

/// Top bar shown on every auth screen: logo + app name on one side and the
/// "مرخص رسمياً" badge on the other.
class AuthBrandBar extends StatelessWidget {
  const AuthBrandBar({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Image.asset(
            'assets/images/app_icon.jpeg',
            width: 48,
            height: 48,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: AppDimensions.spacingSmall + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مساعد',
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'صيدليتك ودوائك في أقرب مكان',
                style: textTheme.bodySmall?.copyWith(color: AppColors.text40),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const _OfficialBadge(),
      ],
    );
  }
}

class _OfficialBadge extends StatelessWidget {
  const _OfficialBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      border: Border.all(color: AppColors.border40),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.verified_outlined, size: 16, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          'مرخص رسمياً',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          title,
          style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        const Divider(height: 1),
        const SizedBox(height: AppDimensions.spacingMedium),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shield_outlined, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              'منصة ${AppConstants.arabicAppName} الدوائية المعتمدة',
              style: textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'جميع الصيدليات المسجلة تخضع لمراجعة ترخيص نقابة الصيادلة ووزارة الصحة',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textPrimary.withValues(alpha: 0.6),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class AuthTermsText extends StatelessWidget {
  const AuthTermsText({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: AppColors.textPrimary.withValues(alpha: 0.7),
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'بالتسجيل، أنت توافق على '),
          TextSpan(
            text: 'شروط الخدمة والخصوصية الطبية',
            style: base?.copyWith(
              color: AppColors.primary,
              decoration: TextDecoration.underline,
            ),
          ),
          const TextSpan(text: ' لتطبيق مساعد.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
