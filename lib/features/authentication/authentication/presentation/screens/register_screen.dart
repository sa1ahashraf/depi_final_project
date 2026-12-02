import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/auth_validators.dart';
import 'package:depi_final_project/core/utils/snackbar_helper.dart';
import 'package:depi_final_project/core/utils/validators.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_field.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_header.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_role_toggle.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/customer_delivery_note.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/license_upload_field.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/pharmacy_location_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  UserRole _role = UserRole.customer;
  PickedLocation? _location;
  PickedLicense? _license;

  bool get _isPharmacy => _role == UserRole.pharmacy;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _onRoleChanged(UserRole role) {
    if (role == _role) return;
    setState(() => _role = role);
    // Clear validation errors left over from the other form.
    _formKey.currentState?.reset();
    _emailController.clear();
    _phoneController.clear();
    _addressController.clear();
    _passwordController.clear();
    _confirmController.clear();
    _location = null;
    _license = null;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<AuthCubit>();
    if (!_isPharmacy) {
      cubit.registerCustomer(
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
      );
      return;
    }

    final location = _location;
    final license = _license;
    if (location == null || license == null) return; // guarded by validators

    cubit.registerPharmacy(
      RegisterPharmacyParams(
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        address: _addressController.text,
        latitude: location.latitude,
        longitude: location.longitude,
        licenseBytes: license.bytes,
        licenseFileName: license.name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure && state.errorMessage != null) {
          SnackbarHelper.showError(context, state.errorMessage!);
        } else if (state.status == AuthStatus.success &&
            state.destination != null) {
          context.go(state.destination!.route);
        }
      },
      builder: (context, state) {
        final loading = state.isLoading;
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppDimensions.pageMargin),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthBrandBar(),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    const AuthTitle(
                      title: 'إنشاء حساب جديد',
                      subtitle: 'انضم لشبكة الرعاية الصيدلانية الأقرب لك',
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    AuthRoleToggle(
                      selected: _role,
                      onChanged: _onRoleChanged,
                      enabled: !loading,
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    Row(
                      children: [
                        Text('لديك حساب بالفعل؟', style: textTheme.bodySmall),
                        TextButton.icon(
                          onPressed: loading
                              ? null
                              : () => context.go(AppRoutes.login),
                          icon: const Icon(Icons.arrow_back, size: 14),
                          label: const Text('تسجيل الدخول'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingSmall),
                    AuthField(
                      label: 'البريد الإلكتروني (Gmail)',
                      sideHint: 'يصلك كود التحقق عليه',
                      controller: _emailController,
                      hint: 'example@gmail.com',
                      prefixIcon: Icons.mail_outline,
                      ltr: true,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      enabled: !loading,
                      validator: AuthValidators.gmail,
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    AuthField(
                      label: _isPharmacy
                          ? 'رقم هاتف الصيدلية'
                          : 'رقم هاتف العميل',
                      sideHint: _isPharmacy
                          ? 'رقم رسمي للرد على العملاء'
                          : 'للتواصل وتأكيد الطلب',
                      controller: _phoneController,
                      hint: '010 1234 5678',
                      prefixIcon: Icons.phone_outlined,
                      ltr: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      enabled: !loading,
                      validator: AppValidators.egyptianPhone,
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    if (_isPharmacy) ...[
                      AuthField(
                        label: 'العنوان التفصيلي للصيدلية',
                        requiredBadge: 'إجباري',
                        controller: _addressController,
                        hint: 'اسم الشارع، رقم العقار، الدور، علامة مميزة (مثال: بجوار مستشفى الأمل)',
                        prefixIcon: Icons.location_on_outlined,
                        maxLines: 3,
                        keyboardType: TextInputType.streetAddress,
                        enabled: !loading,
                        validator: AuthValidators.address,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'يظهر هذا العنوان للعملاء ومندوبي الشحن بدقة.',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppDimensions.spacingMedium),
                      PharmacyLocationField(
                        enabled: !loading,
                        onChanged: (loc) => _location = loc,
                      ),
                      const SizedBox(height: AppDimensions.spacingMedium),
                      LicenseUploadField(
                        enabled: !loading,
                        onChanged: (file) => _license = file,
                      ),
                      const SizedBox(height: AppDimensions.spacingMedium),
                    ] else ...[
                      const CustomerDeliveryNote(),
                      const SizedBox(height: AppDimensions.spacingMedium),
                    ],
                    AuthPasswordField(
                      label: 'كلمة المرور',
                      controller: _passwordController,
                      textInputAction: TextInputAction.next,
                      validator: AppValidators.password,
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    AuthPasswordField(
                      label: 'تأكيد كلمة المرور',
                      confirm: true,
                      controller: _confirmController,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) => AppValidators.confirmPassword(
                        v,
                        _passwordController.text,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    const AuthTermsText(),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    PrimaryButton(
                      label: _isPharmacy
                          ? 'تسجيل بيانات الصيدلية والترخيص'
                          : 'إنشاء حساب عميل',
                      icon: const Icon(Icons.arrow_back, size: 18),
                      isLoading: loading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    const AuthFooter(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
