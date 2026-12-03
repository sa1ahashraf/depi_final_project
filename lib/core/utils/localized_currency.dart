import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';

extension LocalizedCurrency on BuildContext {
  String formatEgp(num amount) =>
      '${amount.toStringAsFixed(2)} ${AppLocalizations.of(this)!.currency}';
}
