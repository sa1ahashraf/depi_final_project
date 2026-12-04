import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/firebase_auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/chat/data/repositories/firebase_chat_repository.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/pharmacy/data/repositories/firebase_pharmacy_repository.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_theme.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/firebase_customer_order_repository.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/core/localization/app_locale_cubit.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MosaedApp extends StatelessWidget {
  final CustomerCartCubit? cartCubit;
  final CustomerOrdersCubit? ordersCubit;
  final AuthCubit? authCubit;
  final SharedPreferences? localePreferences;
  final ChatCubit? chatCubit;
  final PharmacyDashboardCubit? pharmacyCubit;

  const MosaedApp({
    super.key,
    this.cartCubit,
    this.ordersCubit,
    this.authCubit,
    this.localePreferences,
    this.chatCubit,
    this.pharmacyCubit,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              authCubit ?? AuthCubit(repository: FirebaseAuthRepository()),
        ),
        BlocProvider(
          create: (context) =>
              chatCubit ?? ChatCubit(repository: FirebaseChatRepository()),
        ),
        BlocProvider(create: (context) => cartCubit ?? CustomerCartCubit()),
        BlocProvider(
          create: (context) =>
              ordersCubit ??
              (CustomerOrdersCubit(
                repository: FirebaseCustomerOrderRepository(
                  seedDemoData: false,
                ),
              )),
        ),
        BlocProvider(
          create: (_) => AppLocaleCubit(preferences: localePreferences),
        ),
        BlocProvider(
          create: (_) =>
              pharmacyCubit ??
              PharmacyDashboardCubit(repository: FirebasePharmacyRepository()),
        ),
      ],
      child: _AuthSessionSyncWrapper(
        child: BlocBuilder<AppLocaleCubit, Locale>(
          builder: (context, locale) => MaterialApp.router(
            debugShowCheckedModeBanner: false,

            // Application Theme
            theme: AppTheme.lightTheme,

            // Language
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,

            // Localization Delegates
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            // Navigation
            routerConfig: AppRouter.router,
          ),
        ),
      ),
    );
  }
}

class _AuthSessionSyncWrapper extends StatefulWidget {
  final Widget child;

  const _AuthSessionSyncWrapper({required this.child});

  @override
  State<_AuthSessionSyncWrapper> createState() =>
      _AuthSessionSyncWrapperState();
}

class _AuthSessionSyncWrapperState extends State<_AuthSessionSyncWrapper> {
  String? _lastSyncedUserId;
  bool _initialSyncStarted = false;
  bool _hasSyncedSession = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lastSyncedUserId ??= context.read<AuthCubit>().currentUserId;
    if (_initialSyncStarted) return;
    _initialSyncStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authCubit = context.read<AuthCubit>();
      final userId = authCubit.currentUserId;
      if (_hasSyncedSession) return;
      _hasSyncedSession = true;
      _lastSyncedUserId = userId;
      context.read<CustomerCartCubit>().syncWithCustomer(userId);
      context.read<CustomerOrdersCubit>().syncWithCustomer(userId);
      _syncPharmacy(context, authCubit.state, userId);
    });
  }

  void _syncPharmacy(BuildContext context, AuthState state, String? userId) {
    final isApprovedPharmacy =
        state.destination == AuthDestination.pharmacyHome ||
        (state.user?.role == UserRole.pharmacy &&
            state.destination != AuthDestination.pharmacyPending &&
            state.destination != AuthDestination.pharmacyRejected);
    context.read<PharmacyDashboardCubit>().syncWithPharmacy(
      isApprovedPharmacy ? userId : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        final nextUserId =
            state.user?.id ?? context.read<AuthCubit>().currentUserId;
        _syncPharmacy(context, state, nextUserId);
        if (nextUserId == _lastSyncedUserId) return;

        final previousUserId = _lastSyncedUserId;
        _lastSyncedUserId = nextUserId;
        _hasSyncedSession = true;

        if (nextUserId == null ||
            (previousUserId != null && previousUserId != nextUserId)) {
          context.read<CustomerCartCubit>().clearCart();
        }
        context.read<CustomerCartCubit>().syncWithCustomer(nextUserId);
        context.read<CustomerOrdersCubit>().syncWithCustomer(nextUserId);
      },
      child: widget.child,
    );
  }
}
