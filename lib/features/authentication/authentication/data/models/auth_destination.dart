import 'package:depi_final_project/core/routing/app_router.dart';

/// Where the user should land after a successful sign-in / session check.
enum AuthDestination {
  unauthenticated,
  verifyEmail,
  customerHome,
  pharmacyHome,
  pharmacyPending,
  pharmacyRejected;

  String get route => switch (this) {
    AuthDestination.unauthenticated => AppRoutes.login,
    AuthDestination.verifyEmail => AppRoutes.verifyEmail,
    AuthDestination.customerHome => AppRoutes.customerHome,
    AuthDestination.pharmacyHome => AppRoutes.pharmacyHome,
    AuthDestination.pharmacyPending => AppRoutes.pharmacyPending,
    AuthDestination.pharmacyRejected => AppRoutes.pharmacyPending,
  };
}
