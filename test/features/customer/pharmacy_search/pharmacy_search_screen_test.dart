import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:depi_final_project/core/theme/app_theme.dart';
import 'package:depi_final_project/core/localization/app_locale_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/screens/pharmacy_details_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/widgets/global_medicine_search_bar.dart';
import 'package:depi_final_project/core/localization/locale_switcher.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/widgets/pharmacy_search_result_card.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/widgets/sort_options_bar.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

import '../pharmacy_details/pharmacy_details_cubit_test.dart';
import 'pharmacy_search_cubit_test.dart';

void main() {
  testWidgets(
    'PharmacySearchScreen renders header, search bar, sort options and pharmacy cards',
    (WidgetTester tester) async {
      final mockRepo = MockPharmacySearchRepository();
      final mockDetailsRepo = MockPharmacyDetailsRepository();
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        mockDetailsRepo.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: BlocProvider(
            create: (_) => AppLocaleCubit(),
            child: PharmacySearchScreen(
              repository: mockRepo,
              pharmacyDetailsRepository: mockDetailsRepo,
              medicineApiService: _localMedicineApiService(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Verify Top Header:
      expect(find.text('البحث في جميع الصيدليات'), findsOneWidget);
      expect(find.text('اضغط لتحديد موقعك'), findsOneWidget);
      expect(find.byType(LocaleSwitcher), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(LocaleSwitcher)).dy,
        lessThan(tester.getTopLeft(find.byType(GlobalMedicineSearchBar)).dy),
      );

      // 2. Verify Search Bar:
      expect(find.byType(GlobalMedicineSearchBar), findsOneWidget);

      // 3. Verify Sort Options:
      expect(find.byType(SortOptionsBar), findsOneWidget);
      expect(find.text('الأقرب إليك'), findsOneWidget);
      expect(find.text('الأعلى تقييماً'), findsOneWidget);
      expect(find.text('الأسرع توصيلاً'), findsOneWidget);
      expect(find.text('الأقل سعراً'), findsOneWidget);

      // 4. Pharmacies are listed with unknown distances until location is set.
      expect(find.byType(PharmacySearchResultCard), findsWidgets);
      expect(find.text('المسافة غير متاحة'), findsWidgets);

      // 5. Test interaction: Enter medicine search "Panadol"
      final searchInput = find.byType(TextField);
      await tester.enterText(searchInput, 'Panadol');
      await tester.pumpAndSettle();

      // Should show results subtitle with query
      expect(find.textContaining('نتائج دواء: "Panadol"'), findsOneWidget);
      expect(find.textContaining('Panadol Extra'), findsWidgets);

      // 6. Tapping a visible pharmacy card opens its details.
      final visibleResultCard = find.byType(PharmacySearchResultCard).first;
      final selectedPharmacy = tester
          .widget<PharmacySearchResultCard>(visibleResultCard)
          .result
          .pharmacy;
      await tester.tap(visibleResultCard);
      await tester.pumpAndSettle();

      // Verify PharmacyDetailsScreen opened with its specific components
      expect(find.byType(PharmacyDetailsScreen), findsOneWidget);
      expect(find.text('صيدلية معتمدة ومرخصة'), findsOneWidget);
      expect(find.text(selectedPharmacy.name), findsOneWidget);
      expect(find.text(selectedPharmacy.address), findsOneWidget);

      // Verify search query carried over into PharmacyDetailsScreen
      expect(find.widgetWithText(TextField, 'Panadol'), findsOneWidget);
      expect(find.text('Panadol Extra'), findsOneWidget);

      // Verify clearing the search resets the query and displays other medicines
      await tester.tap(find.byIcon(Icons.cancel_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Congestal Tablets'), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping different pharmacy opens its specific details and address',
    (WidgetTester tester) async {
      final mockRepo = MockPharmacySearchRepository();
      final mockDetailsRepo = MockPharmacyDetailsRepository();
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        mockDetailsRepo.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: BlocProvider(
            create: (_) => AppLocaleCubit(),
            child: PharmacySearchScreen(
              repository: mockRepo,
              pharmacyDetailsRepository: mockDetailsRepo,
              medicineApiService: _localMedicineApiService(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final visibleResultCard = find.byType(PharmacySearchResultCard).first;
      final selectedPharmacy = tester
          .widget<PharmacySearchResultCard>(visibleResultCard)
          .result
          .pharmacy;
      await tester.tap(visibleResultCard);
      await tester.pumpAndSettle();

      expect(find.byType(PharmacyDetailsScreen), findsOneWidget);
      expect(find.text(selectedPharmacy.name), findsOneWidget);
      expect(find.text(selectedPharmacy.address), findsOneWidget);
    },
  );
}

MedicineApiService _localMedicineApiService() {
  final catalog = generate120Medicines()
      .map(
        (item) => {
          'commercial_name_en': '${item.name} ${item.unitDescription}',
          'price_egp': item.price,
        },
      )
      .toList();
  return MedicineApiService(
    client: MockClient(
      (_) async => http.Response.bytes(utf8.encode(jsonEncode(catalog)), 200),
    ),
  );
}
