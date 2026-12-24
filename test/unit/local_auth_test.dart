import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/data/auth/local_auth_service.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'LocalAuthService authenticates hashed users and persists session',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final storage = freshStorage();
      final Organization org = await const SetupService(testIds)
          .createOrganization(
            storage,
            name: 'Auth Co',
            baseCurrency: 'SAR',
            adminEmail: 'admin@example.com',
            passwordHash: PasswordHasher.hash('secret123'),
          );
      const LocalAuthService auth = LocalAuthService();
      expect(await auth.requiresSignIn(storage, org.id), isTrue);
      expect(
        await auth.signIn(
          storage,
          organizationId: org.id,
          email: 'admin@example.com',
          password: 'wrong',
        ),
        isNull,
      );
      final AppUser? user = await auth.signIn(
        storage,
        organizationId: org.id,
        email: 'ADMIN@example.com',
        password: 'secret123',
      );
      expect(user, isNotNull);
      expect(user!.role, AppRole.admin);
      expect(user.has(Permissions.journalPost), isTrue);
      expect(await auth.restoreSession(storage, org), isNotNull);
      await auth.signOut();
      expect(await auth.restoreSession(storage, org), isNull);
    },
  );
}
