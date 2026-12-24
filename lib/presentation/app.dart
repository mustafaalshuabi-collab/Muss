// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/router/app_router.dart';

class MussApp extends ConsumerWidget {
  const MussApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Locale locale = ref.watch(localeProvider);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final GoRouter router = ref.watch(appRouterProvider);
    final TextDirection direction = AppLocalizations.isArabic(locale)
        ? TextDirection.rtl
        : TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      child: MaterialApp.router(
        title: 'MUSS',
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        supportedLocales: AppLocalizations.supported,
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        builder: (BuildContext context, Widget? child) {
          final double scale = MediaQuery.textScalerOf(context).scale(1);
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale.clamp(0.85, 1.3))),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
