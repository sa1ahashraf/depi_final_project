import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/auth_validators.dart';
import 'package:depi_final_project/core/utils/snackbar_helper.dart';
import 'package:depi_final_project/core/utils/validators.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_field.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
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
              padding: const EdgeInsets.all(AppDimensions.pageMargin),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthBrandBar(),
                    const SizedBox(height: AppDimensions.spacingXLarge),
                    const AuthTitle(
                      title: 'تسجيل الدخول',
                      subtitle: 'سعداء بعودتك، سجّل دخولك للمتابعة',
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    AuthField(
                      label: 'البريد الإلكتروني (Gmail)',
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
                    AuthPasswordField(
                      label: 'كلمة المرور',
                      controller: _passwordController,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) => AppValidators.required(v),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: loading
                            ? null
                            : () => context.push(AppRoutes.forgotPassword),
                        child: const Text('نسيت كلمة المرور؟'),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingSmall),
                    PrimaryButton(
                      label: 'تسجيل الدخول',
                      icon: const Icon(Icons.arrow_back, size: 18),
                      isLoading: loading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppDimensions.spacingMedium),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('ليس لديك حساب؟', style: textTheme.bodyMedium),
                        TextButton(
                          onPressed: loading
                              ? null
                              : () => context.go(AppRoutes.register),
                          child: const Text('إنشاء حساب جديد'),
                        ),
                      ],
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
