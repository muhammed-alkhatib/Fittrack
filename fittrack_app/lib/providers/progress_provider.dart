import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/patterns/creational/api_client_singleton.dart';
import '../models/fitness_progress_model.dart';
import '../models/workout_program_model.dart';
import '../services/local_fitness_store.dart';

class ProgressProvider extends ChangeNotifier {
  ProgressProvider({this.store, ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient() {
    _state = FitnessProgressModel().copyWith(apiEndpoint: _apiClient.baseUrl);
  }

  final LocalFitnessStore? store;
  final ApiClient _apiClient;
  final Completer<void> _ready = Completer<void>();
  late FitnessProgressModel _state;
  Future<void> _pendingSave = Future<void>.value();
  bool _isDisposed = false;

  bool isLoading = true;
  bool isCheckingConnection = false;
  bool? isApiConnected;
  String? apiStatusMessage;
  String? persistenceError;

  static const fitnessGoals = ['Bulking', 'Cutting', 'Maintenance'];

  FitnessProgressModel get state => _state;
  Future<void> get ready => _ready.future;
  double? get weightKg => _state.weightKg;
  double? get heightCm => _state.heightCm;
  String get fitnessGoal => _state.fitnessGoal;
  int get dailyCalorieTarget => _state.dailyCalorieTarget;
  double get dailyProteinTarget => _state.dailyProteinTarget;
  String get distanceUnit => _state.distanceUnit;
  String get weightUnit => _state.weightUnit;
  String get apiEndpoint => _state.apiEndpoint;
  int get totalXp => _state.totalXp;
  int get level => _state.level;
  FitnessRank get rank => _state.rank;
  int get currentProgramDay => _state.currentProgramDay;
  int get completedCycles => _state.completedCycles;
  int get completedWorkouts => _state.completedWorkouts;
  int get currentStreak {
    final lastWorkout = DateTime.tryParse(_state.lastWorkoutDate ?? '');
    if (lastWorkout == null) return 0;
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    if (_dateKey(lastWorkout) == _dateKey(today) ||
        _dateKey(lastWorkout) == _dateKey(yesterday)) {
      return _state.currentStreak;
    }
    return 0;
  }

  List<String> get unlockedMedalIds => _state.unlockedMedalIds;

  double? get displayedWeight => _state.weightKg == null
      ? null
      : _state.weightUnit == 'lbs'
      ? _state.weightKg! * 2.2046226218
      : _state.weightKg;

  double get displayedRunDistanceFactor =>
      _state.distanceUnit == 'mi' ? 1 / 1609.344 : 1 / 1000;

  FitnessProgressModel get _defaultState =>
      FitnessProgressModel().copyWith(apiEndpoint: _apiClient.baseUrl);

  Future<void> load() async {
    final localStore = store;
    if (localStore == null) {
      isLoading = false;
      notifyListeners();
      _completeReady();
      return;
    }

    isLoading = true;
    persistenceError = null;
    notifyListeners();
    try {
      final restored = await localStore.load(defaults: _defaultState);
      _apiClient.updateBaseUrl(restored.apiEndpoint);
      _state = restored;
    } catch (exception) {
      persistenceError = 'Could not load saved profile data: $exception';
    } finally {
      isLoading = false;
      notifyListeners();
      _completeReady();
    }
  }

  void setWeight(double value) {
    _validatePositive(value, 'Weight');
    final weightKg = _state.weightUnit == 'lbs' ? value / 2.2046226218 : value;
    _commit(_state.copyWith(weightKg: weightKg));
  }

  void setHeight(double value) {
    _validatePositive(value, 'Height');
    _commit(_state.copyWith(heightCm: value));
  }

  void setFitnessGoal(String goal) {
    if (!fitnessGoals.contains(goal)) {
      throw ArgumentError.value(goal, 'goal', 'Unsupported fitness goal.');
    }
    _commit(_state.copyWith(fitnessGoal: goal));
  }

  void setDailyCalorieTarget(int value) {
    _validatePositive(value.toDouble(), 'Daily calorie target');
    _commit(_state.copyWith(dailyCalorieTarget: value));
  }

  void setDailyProteinTarget(double value) {
    _validatePositive(value, 'Daily protein target');
    _commit(_state.copyWith(dailyProteinTarget: value));
  }

  void setDistanceUnit(String unit) {
    if (!const {'km', 'mi'}.contains(unit)) {
      throw ArgumentError.value(unit, 'unit', 'Use km or mi.');
    }
    _commit(_state.copyWith(distanceUnit: unit));
  }

  void setWeightUnit(String unit) {
    if (!const {'kg', 'lbs'}.contains(unit)) {
      throw ArgumentError.value(unit, 'unit', 'Use kg or lbs.');
    }
    _commit(_state.copyWith(weightUnit: unit));
  }

  void updateApiEndpoint(String endpoint) {
    _apiClient.updateBaseUrl(endpoint);
    isApiConnected = null;
    apiStatusMessage = null;
    _commit(_state.copyWith(apiEndpoint: _apiClient.baseUrl));
  }

  void recordWorkoutCompleted(String muscleGroup, {DateTime? completedAt}) {
    final now = completedAt ?? DateTime.now();
    final today = _dateKey(now);
    final previousDate = DateTime.tryParse(_state.lastWorkoutDate ?? '');
    final yesterday = now.subtract(const Duration(days: 1));
    final streak = _state.lastWorkoutDate == today
        ? _state.currentStreak
        : previousDate != null && _dateKey(previousDate) == _dateKey(yesterday)
        ? _state.currentStreak + 1
        : 1;
    final totalXp = _state.totalXp + 100;
    final completedWorkouts = _state.completedWorkouts + 1;
    final advancesProgram = _state.lastProgramDate != today;
    final currentDay = _state.currentProgramDay;
    final completedCycle = advancesProgram && currentDay == 28;
    final nextDay = !advancesProgram
        ? currentDay
        : completedCycle
        ? 1
        : currentDay + 1;
    final completedCycles = _state.completedCycles + (completedCycle ? 1 : 0);
    final levelsUp = totalXp ~/ 500 > _state.totalXp ~/ 500;
    final rankMilestone = levelsUp && (totalXp ~/ 500 + 1) % 5 == 0;
    final advanceRank = completedCycle || rankMilestone;
    final unlocked = Set<String>.from(_state.unlockedMedalIds);
    if (muscleGroup == 'Legs' ||
        muscleGroup == 'Leg Day' ||
        muscleGroup == 'Quads' ||
        muscleGroup == 'Hamstrings') {
      if (_state.legWorkoutCount + 1 >= 5) unlocked.add('leg_day_master');
    }
    if (muscleGroup == 'Chest' || muscleGroup == 'Chest Day') {
      if (_state.chestWorkoutCount + 1 >= 5) unlocked.add('chest_crusher');
    }
    if (streak >= 7) unlocked.add('seven_day_streak');
    if (completedCycle) unlocked.add('28_day_finisher');

    _commit(
      _state.copyWith(
        totalXp: totalXp,
        rankIndex: advanceRank
            ? (_state.rankIndex + 1)
                  .clamp(0, FitnessRank.values.length - 1)
                  .toInt()
            : _state.rankIndex,
        currentProgramDay: nextDay,
        completedCycles: completedCycles,
        completedWorkouts: completedWorkouts,
        currentStreak: streak,
        lastProgramDate: advancesProgram ? today : _state.lastProgramDate,
        lastWorkoutDate: today,
        chestWorkoutCount:
            _state.chestWorkoutCount +
            (muscleGroup == 'Chest' || muscleGroup == 'Chest Day' ? 1 : 0),
        legWorkoutCount:
            _state.legWorkoutCount +
            (muscleGroup == 'Legs' ||
                    muscleGroup == 'Leg Day' ||
                    muscleGroup == 'Quads' ||
                    muscleGroup == 'Hamstrings'
                ? 1
                : 0),
        unlockedMedalIds: unlocked.toList(),
      ),
    );
  }

  bool completeRecoveryDay({DateTime? completedAt}) {
    final today = _dateKey(completedAt ?? DateTime.now());
    if (_state.lastProgramDate == today) return false;
    final programDay = WorkoutProgramModel.dayAt(_state.currentProgramDay);
    if (!programDay.isRestDay) return false;

    final completedCycle = _state.currentProgramDay == 28;
    final unlocked = Set<String>.from(_state.unlockedMedalIds);
    if (completedCycle) unlocked.add('28_day_finisher');
    _commit(
      _state.copyWith(
        currentProgramDay: completedCycle ? 1 : _state.currentProgramDay + 1,
        lastProgramDate: today,
        completedCycles: _state.completedCycles + (completedCycle ? 1 : 0),
        rankIndex: completedCycle
            ? (_state.rankIndex + 1)
                  .clamp(0, FitnessRank.values.length - 1)
                  .toInt()
            : _state.rankIndex,
        unlockedMedalIds: unlocked.toList(),
      ),
    );
    return true;
  }

  void recordNutritionLogged([DateTime? loggedAt]) {
    final date = _dateKey(loggedAt ?? DateTime.now());
    final dates = Set<String>.from(_state.nutritionLoggedDates)..add(date);
    final unlocked = Set<String>.from(_state.unlockedMedalIds);
    if (dates.length >= 7) unlocked.add('nutrition_tracker');
    _commit(
      _state.copyWith(
        nutritionLoggedDates: dates.toList()..sort(),
        unlockedMedalIds: unlocked.toList(),
      ),
    );
  }

  Future<void> checkApiConnection() async {
    isCheckingConnection = true;
    isApiConnected = null;
    apiStatusMessage = null;
    notifyListeners();
    try {
      await _apiClient.checkConnection();
      isApiConnected = true;
      apiStatusMessage = 'Connected to API';
    } catch (exception) {
      isApiConnected = false;
      apiStatusMessage = exception.toString();
    } finally {
      isCheckingConnection = false;
      notifyListeners();
    }
  }

  void _commit(FitnessProgressModel next) {
    _state = next;
    persistenceError = null;
    notifyListeners();
    final localStore = store;
    if (localStore == null) return;

    _pendingSave = _pendingSave.then((_) => _persist(localStore, next));
  }

  Future<void> flush() => _pendingSave;

  Future<void> _persist(
    LocalFitnessStore store,
    FitnessProgressModel snapshot,
  ) async {
    try {
      await store.save(snapshot);
      persistenceError = null;
    } catch (exception) {
      persistenceError = 'Could not save profile data: $exception';
    }
    if (!_isDisposed) notifyListeners();
  }

  void _validatePositive(double value, String field) {
    if (!value.isFinite || value <= 0) {
      throw ArgumentError.value(value, field, 'Must be greater than zero.');
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  void _completeReady() {
    if (!_ready.isCompleted) _ready.complete();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
