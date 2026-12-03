import 'package:depi_final_project/core/localization/app_locale_cubit.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LocaleSwitcher extends StatelessWidget {
  const LocaleSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeCubit = context.read<AppLocaleCubit?>();
    if (localeCubit == null) {
      return _buildSwitcher(
        context,
        Localizations.localeOf(context),
        l10n,
        null,
      );
    }

    return BlocBuilder<AppLocaleCubit, Locale>(
      bloc: localeCubit,
      builder: (context, locale) =>
          _buildSwitcher(context, locale, l10n, localeCubit),
    );
  }

  Widget _buildSwitcher(
    BuildContext context,
    Locale locale,
    AppLocalizations l10n,
    AppLocaleCubit? localeCubit,
  ) {
    final selectedLocale = locale.languageCode == 'en'
        ? const Locale('en')
        : const Locale('ar');

    return Container(
      width: 136,
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Locale>(
          value: selectedLocale,
          isExpanded: true,
          icon: const Icon(Icons.language_rounded, size: 18),
          borderRadius: BorderRadius.circular(12),
          items: [
            DropdownMenuItem(
              value: const Locale('ar'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(l10n.languageArabicNative),
              ),
            ),
            DropdownMenuItem(
              value: const Locale('en'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(l10n.languageEnglishNative),
              ),
            ),
          ],
          onChanged: localeCubit == null
              ? null
              : (newLocale) async {
                  if (newLocale == null) return;
                  try {
                    await localeCubit.setLocale(newLocale);
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                  }
                },
        ),
      ),
    );
  }
}
