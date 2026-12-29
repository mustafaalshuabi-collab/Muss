// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/presentation/features/update/update_dialog.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/update_fixtures.dart';

Future<ProviderContainer> _openDialog(
  WidgetTester tester, {
  required Locale locale,
  required UpdateManifest manifest,
  FakeUpdateStore? store,
}) async {
  tester.view.physicalSize = const Size(430, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final FakeUpdateStore updateStore = store ?? FakeUpdateStore();
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      updateStoreProvider.overrideWith((Ref ref) async => updateStore),
      installedVersionSourceProvider.overrideWithValue(
        FakeInstalledVersionSource(
          const InstalledVersion(versionName: '0.2.1', versionCode: 40),
        ),
      ),
      updateMetadataSourceProvider.overrideWithValue(
        FakeMetadataSource(manifest),
      ),
      updatePlatformProvider.overrideWithValue(FakeUpdatePlatform()),
      apkDownloaderProvider.overrideWithValue(FakeApkDownloader()),
      nowProvider.overrideWith(
        (Ref ref) => () => DateTime.utc(2026, 12, 29, 10),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container
      .read(updateControllerProvider.notifier)
      .checkForUpdate(manual: true);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Directionality(
        textDirection: AppLocalizations.isArabic(locale)
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supported,
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (BuildContext _) => const UpdateDialog(),
                    );
                  },
                  child: const Text('Open update dialog'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open update dialog'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('English dialog shows exact title, versions, notes and actions', (
    WidgetTester tester,
  ) async {
    final FakeUpdateStore store = FakeUpdateStore();
    final ProviderContainer container = await _openDialog(
      tester,
      locale: const Locale('en'),
      manifest: testManifest(),
      store: store,
    );

    expect(find.text('A New MUSS Update Is Available!'), findsOneWidget);
    expect(find.text('Current version'), findsOneWidget);
    expect(find.text('Latest version'), findsOneWidget);
    expect(find.text('0.2.1 (40)'), findsOneWidget);
    expect(find.textContaining('0.3.0 (41)'), findsWidgets);
    expect(find.text("What's New"), findsOneWidget);
    expect(
      find.text('Safer updates and improved reliability.'),
      findsOneWidget,
    );
    expect(find.text('New Features'), findsOneWidget);
    expect(find.text('Automatic update checks'), findsOneWidget);
    expect(find.text('Improvements'), findsOneWidget);
    expect(find.text('Faster downloads'), findsOneWidget);
    expect(find.text('Bug Fixes'), findsOneWidget);
    expect(find.text('Fixed resume after interruption'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Remind Me Later'), findsOneWidget);

    await tester.tap(find.text('Remind Me Later'));
    await tester.pumpAndSettle();

    expect(find.text('A New MUSS Update Is Available!'), findsNothing);
    expect(container.read(updateControllerProvider).phase, UpdatePhase.idle);
    expect(store.snoozedVersionCode, 41);
  });

  testWidgets('Arabic dialog renders RTL localized copy and actions', (
    WidgetTester tester,
  ) async {
    await _openDialog(
      tester,
      locale: const Locale('ar'),
      manifest: testManifest(),
    );

    expect(
      find.text('يتوفر تحديث جديد لتطبيق مُسّ!'),
      findsOneWidget,
    );
    expect(find.text('الإصدار الحالي'), findsOneWidget);
    expect(find.text('أحدث إصدار'), findsOneWidget);
    expect(find.text('ما الجديد'), findsOneWidget);
    expect(
      find.text('تحديثات أكثر أمانًا وموثوقية.'),
      findsOneWidget,
    );
    expect(find.text('تحديث الآن'), findsOneWidget);
    expect(find.text('ذكّرني لاحقًا'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(UpdateDialog))),
      TextDirection.rtl,
    );
  });

  testWidgets('mandatory update hides Remind Me Later and shows notice', (
    WidgetTester tester,
  ) async {
    await _openDialog(
      tester,
      locale: const Locale('en'),
      manifest: testManifest(mandatory: true),
    );

    expect(find.text('A New MUSS Update Is Available!'), findsOneWidget);
    expect(
      find.text('Important update — required to continue'),
      findsOneWidget,
    );
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Remind Me Later'), findsNothing);
  });
}
