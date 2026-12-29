// ignore_for_file: deprecated_member_use
import '../helpers/fixtures.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:muss/presentation/app.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/update_fixtures.dart';

Future<InMemoryStorage> seededStorage() async {
  final InMemoryStorage storage = freshStorage();
  final Organization org = await createTestOrganization(
    storage,
    name: 'MUSS Widget Co',
  );
  await postSimpleJournal(
    storage,
    organizationId: org.id,
    debitAccountId: acc(org.id, '1010'),
    creditAccountId: acc(org.id, '3110'),
    amount: money('10000.00'),
  );
  return storage;
}

Widget buildApp(InMemoryStorage storage) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      storageProvider.overrideWith((Ref ref) async => storage),
      backendConfigProvider.overrideWith((Ref ref) async => null),
      updateStoreProvider.overrideWith((Ref ref) async => FakeUpdateStore()),
      installedVersionSourceProvider.overrideWithValue(
        FakeInstalledVersionSource(
          const InstalledVersion(versionName: '0.3.0', versionCode: 41),
        ),
      ),
      updateMetadataSourceProvider.overrideWithValue(
        FakeMetadataSource(testManifest()),
      ),
      updatePlatformProvider.overrideWithValue(FakeUpdatePlatform()),
      apkDownloaderProvider.overrideWithValue(FakeApkDownloader()),
      nowProvider.overrideWith(
        (Ref ref) =>
            () => DateTime.utc(2026, 12, 29, 10),
      ),
    ],
    // Avoid disposing the container while async provider futures settle.
  );
  addTearDown(container.dispose);
  return UncontrolledProviderScope(
    container: container,
    child: const MussApp(),
  );
}

const AppStrings arStrings = AppStrings('ar');

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'muss_locale': 'ar',
      'muss_theme_mode': 'light',
    });
  });

  testWidgets('renders Arabic RTL dashboard with statement-derived metrics', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final InMemoryStorage storage = await seededStorage();

    await tester.pumpWidget(buildApp(storage));
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(MaterialApp))),
      TextDirection.rtl,
    );
    expect(find.textContaining(arStrings.appName), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/muss_logo.png',
      ),
      findsWidgets,
    );
    expect(
      find.textContaining(money('10000.00').format(locale: 'ar')),
      findsWidgets,
    );
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('switches to English LTR and opens report catalog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final InMemoryStorage storage = await seededStorage();

    await tester.pumpWidget(buildApp(storage));
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(MaterialApp))),
      TextDirection.rtl,
    );
    await tester.tap(find.byTooltip(arStrings.language));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(MaterialApp))),
      TextDirection.ltr,
    );
    expect(find.textContaining('MUSS'), findsWidgets);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Report Catalog'), findsOneWidget);
    expect(find.text('Report Filters'), findsOneWidget);
    expect(find.text('Trial Balance'), findsWidgets);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tax Rates'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tax Rates'), findsOneWidget);
  });

  testWidgets('password-protected organization shows branded sign-in', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final InMemoryStorage storage = freshStorage();
    await const SetupService(testIds).createOrganization(
      storage,
      name: 'Locked Co',
      baseCurrency: 'SAR',
      adminEmail: 'admin@example.com',
      passwordHash: PasswordHasher.hash('secret123'),
    );

    await tester.pumpWidget(buildApp(storage));
    await tester.pumpAndSettle();

    expect(find.text(arStrings.signIn), findsOneWidget);
    expect(find.text(arStrings.email), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/muss_logo.png',
      ),
      findsOneWidget,
    );
  });
}
