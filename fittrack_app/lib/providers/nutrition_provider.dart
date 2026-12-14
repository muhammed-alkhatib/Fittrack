import 'package:flutter/foundation.dart';

import '../models/daily_nutrition_log.dart';
import '../models/meal_model.dart';
import '../services/local_fitness_store.dart';
import '../services/nutrition_service.dart';
import 'progress_provider.dart';

/// MVVM ViewModel managing daily nutrition entries, sticky notes (`Not`),
/// and chronological per-day history keyed by `YYYY-MM-DD`.
///
/// Educational note:
/// Local persistence via [LocalFitnessStore] guarantees that meals, macro totals,
/// and daily sticky notes work reliably even when the FastAPI backend is offline,
/// while syncing to [NutritionService] whenever the API is reachable.
class NutritionProvider extends ChangeNotifier {
  NutritionProvider({
    NutritionService? service,
    this.progress,
    this.store,
  }) : _service = service ?? NutritionService() {
    _selectedDateKey = formatDateKey(DateTime.now());
  }

  final NutritionService _service;
  final ProgressProvider? progress;
  final LocalFitnessStore? store;

  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? syncWarning;

  late String _selectedDateKey;
  final Map<String, DailyNutritionLog> _dailyLogs = {};
  int _remoteStreak = 0;

  String get todayKey => formatDateKey(DateTime.now());
  String get selectedDateKey => _selectedDateKey;
  bool get isViewingToday => _selectedDateKey == todayKey;

  DailyNutritionLog get activeDayLog =>
      _dailyLogs[_selectedDateKey] ??
      DailyNutritionLog(dateKey: _selectedDateKey);

  DailyNutritionLog get todayLog =>
      _dailyLogs[todayKey] ?? DailyNutritionLog(dateKey: todayKey);

  /// Backward-compatible summary map used by `ProgressView` (Today) and tests.
  Map<String, dynamic> get summary => {
    'calories': todayLog.totalCalories,
    'protein': todayLog.totalProtein,
    'streak': streak,
    'meals': todayLog.meals.map((m) => m.toStorageJson()).toList(),
  };

  /// Active day totals for `NutritionView`.
  int get activeCalories => activeDayLog.totalCalories;
  double get activeProtein => activeDayLog.totalProtein;
  String get activeNote => activeDayLog.note;
  List<MealModel> get meals => activeDayLog.meals;

  /// Chronological day-by-day history sorted newest-first.
  List<DailyNutritionLog> get historyDays {
    final items = _dailyLogs.values.where((log) => log.hasActivity).toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return items;
  }

  /// Computes consecutive logged days ending today or yesterday, falling back
  /// to the backend streak if higher.
  int get streak {
    final activeDates = _dailyLogs.values
        .where((log) => log.meals.isNotEmpty)
        .map((log) => log.dateKey)
        .toSet();
    if (activeDates.isEmpty) return _remoteStreak;

    var count = 0;
    var cursor = DateTime.now();
    if (!activeDates.contains(formatDateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (activeDates.contains(formatDateKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count > _remoteStreak ? count : _remoteStreak;
  }

  static String formatDateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Switches the active viewing/editing day (`YYYY-MM-DD`).
  void selectDate(String dateKey) {
    if (_selectedDateKey == dateKey) return;
    _selectedDateKey = dateKey;
    notifyListeners();
  }

  /// Returns a specific day's log safely, even if no meals/note exist yet.
  DailyNutritionLog logForDate(String dateKey) =>
      _dailyLogs[dateKey] ?? DailyNutritionLog(dateKey: dateKey);

  /// Loads locally persisted per-day logs first, then attempts to refresh
  /// today's meals from the FastAPI backend without discarding local history.
  Future<void> loadDailySummary() async {
    isLoading = true;
    error = null;
    syncWarning = null;
    notifyListeners();

    try {
      final localStore = store;
      if (localStore != null) {
        final stored = await localStore.loadNutritionLogs();
        _dailyLogs
          ..clear()
          ..addAll(stored);
      }

      try {
        final remoteSummary = await _service.getDailySummary();
        _remoteStreak = (remoteSummary['streak'] as num?)?.toInt() ?? 0;
        final remoteMeals = (remoteSummary['meals'] as List? ?? const [])
            .map(
              (item) =>
                  MealModel.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList();

        if (remoteMeals.isNotEmpty) {
          final existingToday = todayLog;
          // Merge remote meals only if local today log is empty or add missing IDs.
          final existingIds = existingToday.meals
              .map((m) => m.id)
              .whereType<int>()
              .toSet();
          final merged = [...existingToday.meals];
          for (final meal in remoteMeals) {
            if (meal.id == null || !existingIds.contains(meal.id)) {
              final alreadyMatched = merged.any(
                (local) =>
                    local.name == meal.name &&
                    local.calories == meal.calories &&
                    local.mealType == meal.mealType,
              );
              if (!alreadyMatched) {
                merged.add(meal);
              }
            }
          }
          _dailyLogs[todayKey] = existingToday.copyWith(meals: merged);
          await _persistLogs();
        }
      } catch (apiException) {
        // Offline-first resilience: keep local daily logs & sticky notes usable.
        syncWarning = apiException.toString();
      }
    } catch (exception) {
      error = exception.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Logs a meal to [dateKey] (defaults to currently selected day), persists
  /// locally, notifies [ProgressProvider], and attempts backend sync for today.
  Future<bool> logMeal({
    required String name,
    required String mealType,
    required int calories,
    required double protein,
    String? dateKey,
  }) async {
    final targetKey = dateKey ?? _selectedDateKey;
    final parsedDate = DateTime.tryParse(targetKey) ?? DateTime.now();
    final now = DateTime.now();
    final loggedAt = DateTime(
      parsedDate.year,
      parsedDate.month,
      parsedDate.day,
      now.hour,
      now.minute,
      now.second,
    );

    isSaving = true;
    error = null;
    syncWarning = null;
    notifyListeners();

    final meal = MealModel(
      id: now.millisecondsSinceEpoch,
      name: name,
      mealType: mealType,
      calories: calories,
      protein: protein,
      loggedAt: loggedAt,
    );

    try {
      final current = logForDate(targetKey);
      _dailyLogs[targetKey] = current.copyWith(meals: [meal, ...current.meals]);
      await _persistLogs();
      progress?.recordNutritionLogged(loggedAt);

      if (targetKey == todayKey) {
        try {
          await _service.logMeal(meal);
        } catch (apiException) {
          syncWarning = apiException.toString();
        }
      }
      return true;
    } catch (exception) {
      error = exception.toString();
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  /// Deletes a meal from [dateKey] (defaults to [selectedDateKey]) and saves.
  Future<void> removeMeal(MealModel meal, {String? dateKey}) async {
    final targetKey = dateKey ?? _selectedDateKey;
    final current = logForDate(targetKey);
    final updatedMeals = List<MealModel>.from(current.meals)..remove(meal);
    _dailyLogs[targetKey] = current.copyWith(meals: updatedMeals);
    await _persistLogs();
    notifyListeners();
  }

  /// Saves or updates the Daily Sticky Note (`Not`) for [dateKey].
  Future<void> updateStickyNote(String note, {String? dateKey}) async {
    final targetKey = dateKey ?? _selectedDateKey;
    final current = logForDate(targetKey);
    _dailyLogs[targetKey] = current.copyWith(note: note);
    await _persistLogs();
    notifyListeners();
  }

  Future<void> _persistLogs() async {
    final localStore = store;
    if (localStore != null) {
      await localStore.saveNutritionLogs(_dailyLogs);
    }
  }
}
