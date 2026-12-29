// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/presentation/features/auth/login_screen.dart';
import 'package:muss/presentation/features/update/update_lifecycle_host.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/router/app_router.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class MussApp extends ConsumerWidget {
  const MussApp({super.key});

  static const List<LocalizationsDelegate<Object>> _delegates =
      <LocalizationsDelegate<Object>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ];

  static Widget _scaleText(BuildContext context, Widget? child) {
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale.clamp(0.85, 1.3))),
      child: child ?? const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Locale locale = ref.watch(localeProvider);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final TextDirection direction = AppLocalizations.isArabic(locale)
        ? TextDirection.rtl
        : TextDirection.ltr;
    final AsyncValue<bool> gate = ref.watch(authGateProvider);
    final GlobalKey<NavigatorState> navigatorKey = ref.watch(
      updateNavigatorKeyProvider,
    );

    Widget buildContent(BuildContext context, Widget? child) {
      return UpdateLifecycleHost(child: _scaleText(context, child));
    }

    Widget app({required Widget home}) => MaterialApp(
      key: const ValueKey<String>('muss-home-app'),
      title: 'MUSS',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: AppLocalizations.supported,
      localizationsDelegates: _delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: buildContent,
      home: home,
    );

    return Directionality(
      textDirection: direction,
      child: gate.when(
        loading: () => app(home: const Scaffold(body: LoadingView())),
        error: (Object error, StackTrace _) => app(
          home: Scaffold(
            body: ErrorView(
              message: '$error',
              onRetry: () => ref.invalidate(authGateProvider),
            ),
          ),
        ),
        data: (bool needsLogin) {
          if (needsLogin) {
            return app(home: const LoginScreen());
          }
          final GoRouter router = ref.watch(appRouterProvider);
          return MaterialApp.router(
            key: const ValueKey<String>('muss-router-app'),
            title: 'MUSS',
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            locale: locale,
            supportedLocales: AppLocalizations.supported,
            localizationsDelegates: _delegates,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            builder: buildContent,
          );
        },
      ),
    );
  }
}
