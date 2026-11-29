import 'dart:typed_data';

import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/firebase_auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_field.dart';
import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';

class PickedLicense {
  final String name;
  final Uint8List bytes;

  const PickedLicense({required this.name, required this.bytes});

  String get sizeLabel {
    final mb = bytes.length / (1024 * 1024);
    return mb >= 1
        ? '${mb.toStringAsFixed(1)} MB'
        : '${(bytes.length / 1024).toStringAsFixed(0)} KB';
  }
}

/// Dashed upload box for the pharmacy practice licence (PDF, max 10MB).
class LicenseUploadField extends FormField<PickedLicense> {
  LicenseUploadField({
    super.key,
    required ValueChanged<PickedLicense?> onChanged,
    bool enabled = true,
  }) : super(
         validator: (value) =>
             value == null ? 'ارفع ملف ترخيص مزاولة المهنة (PDF)' : null,
         builder: (state) => _LicenseBox(
           state: state,
           enabled: enabled,
           onChanged: (file) {
             state.didChange(file);
             onChanged(file);
           },
         ),
       );
}

class _LicenseBox extends StatelessWidget {
  const _LicenseBox({
    required this.state,
    required this.onChanged,
    required this.enabled,
  });

  final FormFieldState<PickedLicense> state;
  final ValueChanged<PickedLicense?> onChanged;
  final bool enabled;

  Future<void> _pick(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      final file = result?.files.single;
      if (file == null) return;

      final bytes = file.bytes;
      if (bytes == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('تعذر قراءة الملف')),
        );
        return;
      }
      if (bytes.length > FirebaseAuthRepository.maxLicenseBytes) {
        messenger.showSnackBar(
          const SnackBar(content: Text('حجم الملف يجب ألا يتجاوز 10MB')),
        );
        return;
      }
      onChanged(PickedLicense(name: file.name, bytes: bytes));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('تعذر اختيار الملف')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final file = state.value;
    final hasError = state.hasError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthFieldLabel(
          label: 'تصريح مزاولة مهنة الصيدلة',
          requiredBadge: '(PDF) إجباري',
          sideHint: 'مستند رسمي معتمد',
        ),
        const SizedBox(height: AppDimensions.spacingSmall),
        InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
          onTap: enabled ? () => _pick(context) : null,
          child: CustomPaint(
            foregroundPainter: _DashedBorderPainter(
              color: hasError ? AppColors.error : AppColors.border,
              radius: AppDimensions.radiusXLarge,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingMedium,
                vertical: AppDimensions.spacingLarge,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
              ),
              child: file == null
                  ? Column(
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primary,
                          child: Icon(
                            Icons.upload_file,
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'اضغط لرفع ملف الترخيص (PDF)',
                          style: textTheme.labelLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'يجب أن يكون التصريح سارياً ومقروءاً (الحد الأقصى 10MB)',
                          style: textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        const Icon(
                          Icons.picture_as_pdf,
                          color: AppColors.error,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.name,
                                style: textTheme.labelLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(file.sizeLabel, style: textTheme.bodySmall),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'إزالة الملف',
                          onPressed: enabled ? () => onChanged(null) : null,
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            state.errorText!,
            style: textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
