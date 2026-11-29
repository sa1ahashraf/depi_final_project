import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/location_parser.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_field.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class PickedLocation {
  final double latitude;
  final double longitude;

  const PickedLocation({required this.latitude, required this.longitude});
}

/// "موقع الصيدلية على الخريطة": GPS button OR a Google Maps link.
class PharmacyLocationField extends FormField<PickedLocation> {
  PharmacyLocationField({
    super.key,
    required ValueChanged<PickedLocation?> onChanged,
    bool enabled = true,
  }) : super(
         validator: (value) =>
             value == null ? 'حدد موقع الصيدلية على الخريطة' : null,
         builder: (state) => _LocationBox(
           state: state,
           enabled: enabled,
           onChanged: (loc) {
             state.didChange(loc);
             onChanged(loc);
           },
         ),
       );
}

class _LocationBox extends StatefulWidget {
  const _LocationBox({
    required this.state,
    required this.onChanged,
    required this.enabled,
  });

  final FormFieldState<PickedLocation> state;
  final ValueChanged<PickedLocation?> onChanged;
  final bool enabled;

  @override
  State<_LocationBox> createState() => _LocationBoxState();
}

class _LocationBoxState extends State<_LocationBox> {
  final _linkController = TextEditingController();
  bool _locating = false;
  String? _linkError;

  @override
  void dispose() {
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _linkError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw 'فعّل خدمة الموقع (GPS) في جهازك ثم حاول مرة أخرى';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw 'لم يتم السماح بالوصول إلى الموقع، فعّله من إعدادات التطبيق';
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _linkController.clear();
      widget.onChanged(
        PickedLocation(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _linkError = e is String ? e : 'تعذر تحديد موقعك الحالي');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onLinkChanged(String value) {
    if (value.trim().isEmpty) {
      setState(() => _linkError = null);
      return;
    }
    final parsed = LocationParser.fromGoogleMapsLink(value);
    if (parsed != null) {
      setState(() => _linkError = null);
      widget.onChanged(
        PickedLocation(latitude: parsed.lat, longitude: parsed.lng),
      );
      return;
    }
    setState(() {
      _linkError = LocationParser.isShortLink(value)
          ? 'الرابط المختصر غير مدعوم، افتحه في الخرائط وانسخ الرابط الكامل'
          : 'الرابط لا يحتوي على إحداثيات صالحة';
    });
    if (widget.state.value != null) widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final location = widget.state.value;
    final errorText = _linkError ?? widget.state.errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthFieldLabel(
          label: 'موقع الصيدلية على الخريطة',
          requiredBadge: 'إجباري',
          sideHint: 'نطاق 15 كم للبحث',
          sideHintColor: AppColors.warning,
        ),
        const SizedBox(height: AppDimensions.spacingSmall),
        Container(
          padding: const EdgeInsets.all(AppDimensions.spacingMedium),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            border: Border.all(
              color: errorText != null ? AppColors.error : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              OutlinedButton.icon(
                onPressed: widget.enabled && !_locating
                    ? _useCurrentLocation
                    : null,
                icon: _locating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location, size: 18),
                label: const Text('تحديد على الخريطة الآن'),
              ),
              const SizedBox(height: AppDimensions.spacingSmall + 4),
              TextField(
                controller: _linkController,
                enabled: widget.enabled,
                onChanged: _onLinkChanged,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                style: textTheme.bodyMedium,
                decoration: const InputDecoration(
                  hintText: 'أو ضع رابط خرائط جوجل (Google Maps Link)',
                  prefixIcon: Icon(
                    Icons.link,
                    size: 20,
                    color: AppColors.text40,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingSmall),
              Text(
                location == null
                    ? 'ضروري لتضمن ظهور صيدليتك في خوارزمية ترتيب الأقرب فالأبعد للعميل.'
                    : 'تم تحديد الموقع (${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)})',
                style: textTheme.bodySmall?.copyWith(
                  color: location == null
                      ? AppColors.textPrimary
                      : AppColors.success,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText,
            style: textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}
