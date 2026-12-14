import '../core/patterns/creational/api_client_singleton.dart';
import '../core/patterns/creational/workout_factory.dart';
import '../models/fitness_progress_model.dart';
import '../models/workout_model.dart';

class WorkoutService {
  final ApiClient _apiClient = ApiClient();

  Future<WorkoutPlan> generateWorkoutPlan(
    String muscleGroup, {
    FitnessRank rank = FitnessRank.bronze,
  }) async {
    return WorkoutFactory.createWorkout(muscleGroup, 45, rank: rank);
  }

  Future<void> saveCompletedWorkout(WorkoutPlan plan) async {
    try {
      await _apiClient.dio.post(
        '/workouts',
        data: {
          'user_id': null,
          'muscle_group': plan.exercises.isEmpty
              ? 'FullBody'
              : plan.exercises.first.muscleGroup,
          'details': plan.toJson(),
        },
      );
    } catch (error) {
      throw ApiException.from(error);
    }
  }
}
