import 'dart:async';

import 'package:depi_final_project/core/constants/app_constants.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/features/authentication/authentication/data/auth_error_mapper.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _isResolving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), _routeBySession);
  }

  /// Restores the Firebase session and opens the right screen:
  /// login, email verification, customer home, or pharmacy pending/home.
  Future<void> _routeBySession() async {
    if (_isResolving) return;
    setState(() {
      _isResolving = true;
      _errorMessage = null;
    });
    try {
      final destination = await context.read<AuthCubit>().checkSession();
      if (!mounted) return;
      context.go(destination.route);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isResolving = false;
        _errorMessage = AuthErrorMapper.map(error);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/app_icon.jpeg',
                width: 180,
                height: 180,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 8),
              Text(
                AppConstants.appName,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                'صيدليتك ودوائك في أقرب مكان',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 48),
            child: _errorMessage == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'جاري التحميل...',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.primary),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: const SizedBox(
                          width: 220,
                          height: 5,
                          child: LinearProgressIndicator(
                            backgroundColor: AppColors.surface,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.error),
                      ),
                      const SizedBox(height: 8),
                      PrimaryButton(
                        label: 'إعادة المحاولة',
                        icon: const Icon(Icons.refresh, size: 18),
                        onPressed: _routeBySession,
                      ),
                    ],
                  ),
          ),
        ),
      ],
    ),
  );
}
