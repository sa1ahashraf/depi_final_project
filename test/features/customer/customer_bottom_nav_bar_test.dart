import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('customer tabs show profile, home, and conversations in order', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(
          bottomNavigationBar: CustomerBottomNavBar(currentIndex: 0),
        ),
      ),
    );

    final navigationBar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(navigationBar.items.map((item) => item.label).toList(), [
      'حسابي',
      'الرئيسية',
      'المحادثات',
    ]);
    expect(navigationBar.currentIndex, 0);
  });
}
