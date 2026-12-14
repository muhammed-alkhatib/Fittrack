import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack_app/core/patterns/creational/workout_factory.dart';
import 'package:fittrack_app/models/fitness_progress_model.dart';

void main() {
  test('each rank tier changes workout load and exercise selection', () {
    final plans = FitnessRank.values
        .map((rank) => WorkoutFactory.createWorkout('Push', 45, rank: rank))
        .toList();
    final mainExercises = plans.map((plan) => plan.exercises[1]).toList();

    expect(
      mainExercises.map((exercise) => exercise.name).toSet().length,
      FitnessRank.values.length,
    );
    expect(mainExercises.map((exercise) => exercise.sets).toList(), [
      3,
      4,
      4,
      5,
      5,
    ]);
    expect(mainExercises.map((exercise) => exercise.reps).toList(), [
      10,
      11,
      12,
      12,
      13,
    ]);
    expect(
      plans.map((plan) => plan.difficulty).toSet().length,
      FitnessRank.values.length,
    );
  });
}
