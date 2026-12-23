import 'dart:ui';

import '../../l10n/generated/app_localizations.dart';

enum AppLang { ro, en }

extension AppLangX on AppLang {
  String get code => this == AppLang.en ? 'en' : 'ro';

  Locale get locale => Locale(code);

  AppLocalizations get l10n => lookupAppLocalizations(locale);

  static AppLang fromCode(String? code) =>
      code == 'en' ? AppLang.en : AppLang.ro;
}
