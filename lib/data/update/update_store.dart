// ignore_for_file: deprecated_member_use
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence for schedule, notification dedup and snooze state.
abstract interface class UpdateStore {
  Future<DateTime?> lastCheckAt();
  Future<void> setLastCheckAt(DateTime at);
  Future<int?> lastNotifiedVersionCode();
  Future<DateTime?> lastNotifiedAt();
  Future<void> markNotified(int versionCode, DateTime at);
  Future<DateTime?> snoozeUntil(int versionCode);
  Future<void> snooze(int versionCode, DateTime until);
}

class SharedPreferencesUpdateStore implements UpdateStore {
  SharedPreferencesUpdateStore(this._prefs);

  static const String _lastCheckKey = 'muss_update_last_check_ms';
  static const String _notifiedCodeKey = 'muss_update_notified_code';
  static const String _notifiedAtKey = 'muss_update_notified_at_ms';
  static const String _snoozeCodeKey = 'muss_update_snooze_code';
  static const String _snoozeUntilKey = 'muss_update_snooze_until_ms';

  final SharedPreferences _prefs;

  DateTime? _readDate(String key) {
    final int? millis = _prefs.getInt(key);
    return millis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  @override
  Future<DateTime?> lastCheckAt() async => _readDate(_lastCheckKey);

  @override
  Future<void> setLastCheckAt(DateTime at) async {
    await _prefs.setInt(_lastCheckKey, at.toUtc().millisecondsSinceEpoch);
  }

  @override
  Future<int?> lastNotifiedVersionCode() async =>
      _prefs.getInt(_notifiedCodeKey);

  @override
  Future<DateTime?> lastNotifiedAt() async => _readDate(_notifiedAtKey);

  @override
  Future<void> markNotified(int versionCode, DateTime at) async {
    await _prefs.setInt(_notifiedCodeKey, versionCode);
    await _prefs.setInt(_notifiedAtKey, at.toUtc().millisecondsSinceEpoch);
  }

  @override
  Future<DateTime?> snoozeUntil(int versionCode) async {
    if (_prefs.getInt(_snoozeCodeKey) != versionCode) return null;
    return _readDate(_snoozeUntilKey);
  }

  @override
  Future<void> snooze(int versionCode, DateTime until) async {
    await _prefs.setInt(_snoozeCodeKey, versionCode);
    await _prefs.setInt(_snoozeUntilKey, until.toUtc().millisecondsSinceEpoch);
  }
}
