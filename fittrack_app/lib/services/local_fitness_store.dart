import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_nutrition_log.dart';
import '../models/fitness_progress_model.dart';
import '../models/run_route_model.dart';

/// Local persistence service backed by `SharedPreferences`.
///
/// Educational note:
/// Using separate storage keys (`fittrack.fitness_state.v1` and
/// `fittrack.nutrition_logs.v1`) prevents schema conflicts and keeps existing
/// profile/XP data safely isolated from daily nutrition & sticky-note records.
class LocalFitnessStore {
  LocalFitnessStore(this._preferences);

  static const _storageKey = 'fittrack.fitness_state.v1';
  static const _nutritionLogsKey = 'fittrack.nutrition_logs.v1';
  static const _runHistoryKey = 'fittrack.run_history.v1';
  final SharedPreferences _preferences;

  static Future<LocalFitnessStore> create() async =>
      LocalFitnessStore(await SharedPreferences.getInstance());

  Future<FitnessProgressModel> load({
    required FitnessProgressModel defaults,
  }) async {
    final encoded = _preferences.getString(_storageKey);
    if (encoded == null) return defaults;

    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved fitness data must be a JSON object.');
    }
    return FitnessProgressModel.fromJson(decoded);
  }

  Future<void> save(FitnessProgressModel state) async {
    final saved = await _preferences.setString(
      _storageKey,
      jsonEncode(state.toJson()),
    );
    if (!saved) {
      throw StateError('Could not save local fitness progress.');
    }
  }

  /// Loads per-day nutrition entries and sticky notes keyed by `YYYY-MM-DD`.
  Future<Map<String, DailyNutritionLog>> loadNutritionLogs() async {
    final encoded = _preferences.getString(_nutritionLogsKey);
    if (encoded == null) return {};

    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) return {};

    final result = <String, DailyNutritionLog>{};
    for (final entry in decoded.entries) {
      if (entry.value is Map) {
        final log = DailyNutritionLog.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
        final key = log.dateKey.isNotEmpty ? log.dateKey : entry.key;
        result[key] = log.copyWith(dateKey: key);
      }
    }
    return result;
  }

  /// Saves the complete map of `YYYY-MM-DD` nutrition logs locally.
  Future<void> saveNutritionLogs(Map<String, DailyNutritionLog> logs) async {
    final payload = <String, dynamic>{
      for (final entry in logs.entries) entry.key: entry.value.toJson(),
    };
    await _preferences.setString(_nutritionLogsKey, jsonEncode(payload));
  }

  /// Loads locally cached run routes when offline or before backend sync.
  Future<List<RunRouteModel>> loadRunHistory() async {
    final encoded = _preferences.getString(_runHistoryKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map>()
        .map((item) => RunRouteModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Saves completed run routes locally so runs persist even offline.
  Future<void> saveRunHistory(List<RunRouteModel> runs) async {
    final payload = runs.map((run) => run.toJson()).toList();
    await _preferences.setString(_runHistoryKey, jsonEncode(payload));
  }
}
