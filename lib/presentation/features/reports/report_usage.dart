import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted preference key storing how often each report has been opened.
const String reportUsagePrefKey = 'muss_report_usage_counts';

Future<Map<String, int>> loadReportUsage() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final String? raw = prefs.getString(reportUsagePrefKey);
  if (raw == null || raw.isEmpty) return const <String, int>{};
  try {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return const <String, int>{};
    final Map<String, int> counts = <String, int>{};
    for (final MapEntry<String, Object?> entry in decoded.entries) {
      final Object? value = entry.value;
      if (value is int) {
        counts[entry.key] = value;
      } else if (value is num) {
        counts[entry.key] = value.toInt();
      }
    }
    return counts;
  } on FormatException {
    return const <String, int>{};
  }
}

Future<void> recordReportUsage(String reportId) async {
  if (reportId.trim().isEmpty) return;
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Map<String, int> counts = Map<String, int>.from(
    await loadReportUsage(),
  );
  counts[reportId] = (counts[reportId] ?? 0) + 1;
  await prefs.setString(reportUsagePrefKey, jsonEncode(counts));
}

final reportUsageProvider = FutureProvider<Map<String, int>>(
  (Ref ref) => loadReportUsage(),
);
