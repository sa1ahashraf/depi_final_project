import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Labelled text field used by all auth forms.
///
/// Layout (RTL): label (+ red required star) on the start side, optional side
/// hint on the end side, then the field with a leading icon.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.sideHint,
    this.sideHintColor,
    this.required = true,
    this.requiredBadge,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.ltr = false,
    this.maxLines = 1,
    this.enabled = true,
    this.inputFormatters,
    this.autofillHints,
    this.onFieldSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? sideHint;
  final Color? sideHintColor;
  final bool required;

  /// e.g. "إجباري" shown in red next to the star (pharmacy form).
  final String? requiredBadge;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;

  /// Latin content (email / phone / password) is typed left-to-right.
  final bool ltr;
  final int maxLines;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthFieldLabel(
          label: label,
          required: required,
          requiredBadge: requiredBadge,
          sideHint: sideHint,
          sideHintColor: sideHintColor,
        ),
        const SizedBox(height: AppDimensions.spacingSmall),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          maxLines: obscureText ? 1 : maxLines,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          onFieldSubmitted: onFieldSubmitted,
          textDirection: ltr ? TextDirection.ltr : null,
          textAlign: ltr ? TextAlign.left : TextAlign.start,
          style: textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            hintTextDirection: ltr ? TextDirection.ltr : null,
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, color: AppColors.text40, size: 20),
            suffixIcon: suffixIcon,
            alignLabelWithHint: maxLines > 1,
          ),
        ),
      ],
    );
  }
}

class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel({
    super.key,
    required this.label,
    this.required = true,
    this.requiredBadge,
    this.sideHint,
    this.sideHintColor,
  });

  final String label;
  final bool required;
  final String? requiredBadge;
  final String? sideHint;
  final Color? sideHintColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(label, style: textTheme.labelLarge),
        if (required) ...[
          const SizedBox(width: 4),
          Text('*', style: textTheme.labelLarge?.copyWith(color: AppColors.error)),
        ],
        if (requiredBadge != null) ...[
          const SizedBox(width: 4),
          Text(
            requiredBadge!,
            style: textTheme.labelMedium?.copyWith(color: AppColors.error),
          ),
        ],
        const Spacer(),
        if (sideHint != null)
          Flexible(
            child: Text(
              sideHint!,
              style: textTheme.bodySmall?.copyWith(
                color: sideHintColor ?? AppColors.textPrimary.withValues(alpha: 0.6),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

/// Password field with the show/hide eye on the end side and a lock icon.
class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.textInputAction,
    this.onFieldSubmitted,
    this.confirm = false,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  /// Uses the "confirm" lock icon variant.
  final bool confirm;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => AuthField(
    label: widget.label,
    controller: widget.controller,
    hint: '••••••••••••',
    obscureText: _obscure,
    ltr: true,
    prefixIcon: widget.confirm ? Icons.lock_reset_outlined : Icons.lock_outline,
    textInputAction: widget.textInputAction,
    onFieldSubmitted: widget.onFieldSubmitted,
    validator: widget.validator,
    autofillHints: const [AutofillHints.password],
    suffixIcon: IconButton(
      onPressed: () => setState(() => _obscure = !_obscure),
      icon: Icon(
        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: AppColors.text40,
        size: 20,
      ),
    ),
  );
}
