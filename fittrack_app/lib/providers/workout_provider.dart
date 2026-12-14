import 'package:flutter/foundation.dart';

import '../models/fitness_progress_model.dart';
import '../models/workout_model.dart';
import '../services/workout_service.dart';
import 'progress_provider.dart';

/// MVVM ViewModel managing workout plan generation, interactive set/weight/reps
/// logging, muscle focus synchronization, and completion XP rewards.
class WorkoutProvider extends ChangeNotifier {
  WorkoutProvider({WorkoutService? service, this.progress})
    : _service = service ?? WorkoutService();

  final WorkoutService _service;
  final ProgressProvider? progress;

  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? completionMessage;
  String muscleGroup = 'Upper Body';
  WorkoutPlan? plan;
  int _sessionCompletedWorkouts = 0;

  final Map<int, List<WorkoutSetLog>> _exerciseSetLogs = {};

  int get completedWorkouts =>
      progress?.completedWorkouts ?? _sessionCompletedWorkouts;

  /// Canonical muscle groups targeted by the active workout's main exercises.
  Set<String> get activeWorkoutMuscles {
    final current = plan;
    if (current == null) return const {};
    return current.exercises
        .where((e) => !e.isWarmUp)
        .map((e) => e.muscleGroup)
        .toSet();
  }

  /// Canonical muscle groups whose exercises in the active plan have all sets completed.
  Set<String> get completedWorkoutMuscles {
    final current = plan;
    if (current == null) return const {};
    final grouped = <String, List<Exercise>>{};
    for (final exercise in current.exercises.where((e) => !e.isWarmUp)) {
      grouped.putIfAbsent(exercise.muscleGroup, () => []).add(exercise);
    }
    return {
      for (final entry in grouped.entries)
        if (entry.value.every((ex) => isExerciseCompleted(ex.id))) entry.key,
    };
  }

  int get totalSetsCount => _exerciseSetLogs.values.fold<int>(
    0,
    (sum, sets) => sum + sets.length,
  );

  int get completedSetsCount => _exerciseSetLogs.values.fold<int>(
    0,
    (sum, sets) => sum + sets.where((s) => s.completed).length,
  );

  List<WorkoutSetLog> setsForExercise(int exerciseId) =>
      List.unmodifiable(_exerciseSetLogs[exerciseId] ?? const []);

  bool isExerciseCompleted(int exerciseId) {
    final logs = _exerciseSetLogs[exerciseId];
    return logs != null && logs.isNotEmpty && logs.every((s) => s.completed);
  }

  Future<void> generateWorkout(String group) async {
    muscleGroup = group;
    isLoading = true;
    error = null;
    completionMessage = null;
    notifyListeners();
    try {
      plan = await _service.generateWorkoutPlan(
        group,
        rank: progress?.rank ?? FitnessRank.bronze,
      );
      _initializeSetLogs(plan);
    } catch (exception) {
      error = exception.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _initializeSetLogs(WorkoutPlan? workout) {
    _exerciseSetLogs.clear();
    if (workout == null) return;
    for (final exercise in workout.exercises) {
      final defaultWeight = _defaultWeightFor(exercise);
      _exerciseSetLogs[exercise.id] = [
        for (var i = 0; i < exercise.sets; i++)
          WorkoutSetLog(
            setNumber: i + 1,
            weightKg: defaultWeight,
            reps: exercise.reps,
          ),
      ];
    }
  }

  double _defaultWeightFor(Exercise exercise) {
    if (exercise.isWarmUp) return 0;
    final lower = exercise.name.toLowerCase();
    if (lower.contains('push-up') ||
        lower.contains('plank') ||
        lower.contains('crunch') ||
        lower.contains('dead bug')) {
      return 0;
    }
    return 20;
  }

  void toggleSetCompleted(int exerciseId, int setIndex) {
    final logs = _exerciseSetLogs[exerciseId];
    if (logs == null || setIndex < 0 || setIndex >= logs.length) return;
    logs[setIndex] = logs[setIndex].copyWith(
      completed: !logs[setIndex].completed,
    );
    notifyListeners();
  }

  void updateSetLog(
    int exerciseId,
    int setIndex, {
    double? weightKg,
    int? reps,
  }) {
    final logs = _exerciseSetLogs[exerciseId];
    if (logs == null || setIndex < 0 || setIndex >= logs.length) return;
    logs[setIndex] = logs[setIndex].copyWith(
      weightKg: weightKg != null && weightKg >= 0 ? weightKg : null,
      reps: reps != null && reps > 0 ? reps : null,
    );
    notifyListeners();
  }

  void addSet(int exerciseId) {
    final logs = _exerciseSetLogs[exerciseId];
    if (logs == null) return;
    final template = logs.isNotEmpty
        ? logs.last
        : const WorkoutSetLog(setNumber: 1, weightKg: 20, reps: 10);
    logs.add(
      WorkoutSetLog(
        setNumber: logs.length + 1,
        weightKg: template.weightKg,
        reps: template.reps,
      ),
    );
    notifyListeners();
  }

  void removeSet(int exerciseId, int setIndex) {
    final logs = _exerciseSetLogs[exerciseId];
    if (logs == null || logs.length <= 1 || setIndex >= logs.length) return;
    logs.removeAt(setIndex);
    for (var i = 0; i < logs.length; i++) {
      logs[i] = logs[i].copyWith(setNumber: i + 1);
    }
    notifyListeners();
  }

  Future<bool> saveWorkout() async {
    final currentPlan = plan;
    if (currentPlan == null) return false;
    isSaving = true;
    error = null;
    completionMessage = null;
    notifyListeners();
    final targetMuscle = currentPlan.exercises.isEmpty
        ? muscleGroup
        : currentPlan.exercises.first.muscleGroup;
    progress?.recordWorkoutCompleted(targetMuscle);
    _sessionCompletedWorkouts++;
    try {
      await _service.saveCompletedWorkout(currentPlan);
      completionMessage = 'Antrenman tamamlandı ve sunucuya kaydedildi (+100 XP).';
      return true;
    } catch (exception) {
      completionMessage = 'Antrenman yerel olarak tamamlandı (+100 XP).';
      error = 'Yerel kayıt başarılı; sunucu senkronizasyonu bekliyor: $exception';
      return true;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
