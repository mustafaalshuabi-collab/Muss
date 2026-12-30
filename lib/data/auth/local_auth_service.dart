import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline authentication against locally stored PBKDF2 password hashes.
/// Cloud deployments additionally support Supabase Auth through
/// `AuthService`; both paths share the same [AppUser] RBAC model.
class LocalAuthService {
  const LocalAuthService();

  static const String sessionKey = 'muss_session_user_id';

  Future<bool> requiresSignIn(StorageExecutor tx, String organizationId) async {
    final List<Map<String, Object?>> users = await tx.query(
      'users',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
    );
    return users.any(
      (Map<String, Object?> u) =>
          ((u['password_hash'] as String?) ?? '').isNotEmpty &&
          (u['is_active'] as int?) != 0,
    );
  }

  Future<AppUser?> restoreSession(
    StorageExecutor tx,
    Organization? organization,
  ) async {
    if (organization == null) return null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? id = prefs.getString(sessionKey);
    if (id == null || id.isEmpty) return null;
    final List<Map<String, Object?>> rows = await tx.query(
      'users',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, organization.id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final AppUser user = AppUser.fromMap(rows.first);
    return user.isActive ? user : null;
  }

  Future<AppUser?> signIn(
    StorageExecutor tx, {
    required String organizationId,
    required String email,
    required String password,
  }) async {
    final String normalized = email.trim().toLowerCase();
    final List<Map<String, Object?>> rows = await tx.query(
      'users',
      where: 'organization_id = ? AND email = ?',
      whereArgs: <Object?>[organizationId, normalized],
      limit: 1,
    );
    Future<void> record({
      required bool success,
      String userId = '',
    }) async {
      try {
        await tx.insert('login_history', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': organizationId,
          'user_id': userId,
          'email': normalized,
          'success': success ? 1 : 0,
          'device_info': 'local',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      } on Exception {
        // Login must never fail because an audit row could not be written.
      }
    }

    if (rows.isEmpty) {
      await record(success: false);
      return null;
    }
    final Map<String, Object?> row = rows.first;
    final String userId = row['id'] as String;
    if ((row['is_active'] as int?) == 0) {
      await record(success: false, userId: userId);
      return null;
    }
    final String hash = (row['password_hash'] as String?) ?? '';
    if (hash.isEmpty || !PasswordHasher.verify(password, hash)) {
      await record(success: false, userId: userId);
      return null;
    }
    await record(success: true, userId: userId);
    await persistSession(userId);
    return AppUser.fromMap(row);
  }

  Future<void> persistSession(String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionKey, userId);
  }

  Future<void> signOut() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionKey);
  }
}
