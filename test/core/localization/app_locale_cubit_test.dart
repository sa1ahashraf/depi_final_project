import 'package:depi_final_project/core/localization/app_locale_cubit.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('loads and persists the selected supported language', () async {
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});
    final preferences = await SharedPreferences.getInstance();
    final cubit = AppLocaleCubit(preferences: preferences);

    expect(cubit.state, const Locale('en'));

    await cubit.setLocale(const Locale('ar'));
    expect(cubit.state, const Locale('ar'));
    expect(preferences.getString('app_locale'), 'ar');

    await expectLater(cubit.setLocale(const Locale('fr')), throwsArgumentError);
    await cubit.close();
  });

  testWidgets('Arabic uses RTL and English uses LTR', (tester) async {
    Future<void> pump(Locale locale) => tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Text(
            Directionality.of(context).name,
            key: const Key('text-direction'),
          ),
        ),
      ),
    );

    await pump(const Locale('ar'));
    expect(find.text('rtl'), findsOneWidget);

    await pump(const Locale('en'));
    expect(find.text('ltr'), findsOneWidget);
  });
}
