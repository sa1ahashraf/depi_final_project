import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/utils/auth_validators.dart';
import 'package:depi_final_project/core/utils/snackbar_helper.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_field.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/auth_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().sendPasswordReset(_emailController.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure && state.errorMessage != null) {
          SnackbarHelper.showError(context, state.errorMessage!);
        } else if (state.info == AuthInfo.passwordResetSent) {
          SnackbarHelper.showSuccess(
            context,
            'إذا كان البريد مسجلاً سيصلك رابط إعادة تعيين كلمة المرور',
          );
          context.pop();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('استعادة كلمة المرور')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.pageMargin),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppDimensions.spacingLarge),
                    const AuthTitle(
                      title: 'نسيت كلمة المرور؟',
                      subtitle: 'اكتب بريدك وسنرسل لك رابط إعادة التعيين',
                    ),
                    const SizedBox(height: AppDimensions.spacingXLarge),
                    AuthField(
                      label: 'البريد الإلكتروني (Gmail)',
                      controller: _emailController,
                      hint: 'example@gmail.com',
                      prefixIcon: Icons.mail_outline,
                      ltr: true,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      enabled: !state.isLoading,
                      validator: AuthValidators.gmail,
                    ),
                    const SizedBox(height: AppDimensions.spacingLarge),
                    PrimaryButton(
                      label: 'إرسال رابط إعادة التعيين',
                      icon: const Icon(Icons.send_outlined, size: 18),
                      isLoading: state.isLoading,
                      onPressed: _submit,
                    ),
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
