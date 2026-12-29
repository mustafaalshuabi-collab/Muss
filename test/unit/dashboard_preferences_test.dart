import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/reports/report_usage.dart';
import 'package:muss/presentation/features/templates/templates_screen.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('report usage counts persist and sanitize malformed values', () async {
    expect(await loadReportUsage(), isEmpty);
    await recordReportUsage('income_statement');
    await recordReportUsage('income_statement');
    await recordReportUsage('trial_balance');
    expect(await loadReportUsage(), <String, int>{
      'income_statement': 2,
      'trial_balance': 1,
    });

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(reportUsagePrefKey, '{not valid json');
    expect(await loadReportUsage(), isEmpty);
    await prefs.setString(
      reportUsagePrefKey,
      jsonEncode(<String, Object?>{'cash_flow': 3, 'bad': 'value'}),
    );
    expect(await loadReportUsage(), <String, int>{'cash_flow': 3});
  });

  test(
    'document template settings sanitize and persist per organization',
    () async {
      expect(const DocumentTemplateSettings().toJson()['style'], 'classic');
      final DocumentTemplateSettings parsed = DocumentTemplateSettings.fromJson(
        <String, Object?>{
          'style': 'unknown',
          'show_logo': false,
          'show_tax_number': 'yes',
          'footer_note': 'Thanks',
          'default_terms': 'Net 15',
        },
      );
      expect(parsed.style, 'classic');
      expect(parsed.showLogo, isFalse);
      expect(parsed.showTaxNumber, isTrue);
      expect(parsed.footerNote, 'Thanks');
      expect(parsed.defaultTerms, 'Net 15');

      final InMemoryStorage storage = freshStorage();
      final Organization org = await createTestOrganization(storage);
      ProviderContainer makeContainer() => ProviderContainer(
        overrides: [
          storageProvider.overrideWith((Ref ref) async => storage),
          activeOrganizationProvider.overrideWith((Ref ref) async => org),
        ],
      );

      final ProviderContainer defaultsContainer = makeContainer();
      addTearDown(defaultsContainer.dispose);
      final DocumentTemplateSettings defaults = await defaultsContainer.read(
        templateSettingsProvider.future,
      );
      expect(defaults.style, 'classic');
      expect(defaults.showLogo, isTrue);

      const DocumentTemplateSettings custom = DocumentTemplateSettings(
        style: 'modern',
        showLogo: false,
        showTaxNumber: false,
        footerNote: 'MUSS footer',
        defaultTerms: 'Due on receipt',
      );
      await storage.insert('app_settings', <String, Object?>{
        'key': templateSettingsKey(org.id),
        'value': jsonEncode(custom.toJson()),
      });
      final ProviderContainer loadedContainer = makeContainer();
      addTearDown(loadedContainer.dispose);
      final DocumentTemplateSettings loaded = await loadedContainer.read(
        templateSettingsProvider.future,
      );
      expect(loaded.style, 'modern');
      expect(loaded.showLogo, isFalse);
      expect(loaded.showTaxNumber, isFalse);
      expect(loaded.footerNote, 'MUSS footer');
      expect(loaded.defaultTerms, 'Due on receipt');

      await storage.update(
        'app_settings',
        <String, Object?>{'value': '{not valid json'},
        where: 'key = ?',
        whereArgs: <Object?>[templateSettingsKey(org.id)],
      );
      final ProviderContainer corruptContainer = makeContainer();
      addTearDown(corruptContainer.dispose);
      final DocumentTemplateSettings fallback = await corruptContainer.read(
        templateSettingsProvider.future,
      );
      expect(fallback.style, 'classic');
      expect(fallback.showLogo, isTrue);
    },
  );
}
