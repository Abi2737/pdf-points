import 'package:floating_app_snackbar/floating_app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_lang.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

class PdfPointsApp extends ConsumerWidget {
  const PdfPointsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final lang = ref.watch(appLangProvider);

    return MaterialApp.router(
      title: 'PdF Points',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: Locale(lang == AppLang.en ? 'en' : 'ro'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => AppSnackBarHost(
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: router,
    );
  }
}
