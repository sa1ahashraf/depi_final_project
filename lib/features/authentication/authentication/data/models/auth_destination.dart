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
    // Customer landing screen that already exists in the project.
    AuthDestination.customerHome => AppRoutes.pharmacyDiscovery,
    AuthDestination.pharmacyHome => AppRoutes.pharmacyHome,
    AuthDestination.pharmacyPending => AppRoutes.pharmacyPending,
    AuthDestination.pharmacyRejected => AppRoutes.pharmacyPending,
  };
}
