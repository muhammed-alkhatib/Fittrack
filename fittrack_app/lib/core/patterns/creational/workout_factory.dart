import '../../../models/fitness_progress_model.dart';
import '../../../models/workout_model.dart';

class WorkoutFactory {
  static WorkoutPlan createWorkout(
    String split,
    int durationMinutes, {
    FitnessRank rank = FitnessRank.bronze,
  }) {
    final templates = _templatesFor(split);
    final rankSets = const [0, 1, 1, 2, 2][rank.index];
    final rankReps = const [0, 1, 2, 2, 3][rank.index];
    final intensity = const [
      'Foundation',
      'Steady',
      'Challenging',
      'Advanced',
      'Elite',
    ][rank.index];
    final primaryMuscle = templates.first.muscleGroup;
    final exercises = <Exercise>[
      Exercise(
        id: 1,
        name: 'Dynamic warm-up',
        muscleGroup: primaryMuscle,
        sets: 1,
        reps: 10,
        duration: 300,
        isWarmUp: true,
        intensity: 'Easy',
      ),
      for (var index = 0; index < templates.length; index++)
        Exercise(
          id: index + 2,
          name: _exerciseNameForTier(split, templates[index].name, index, rank),
          muscleGroup: templates[index].muscleGroup,
          sets: templates[index].sets + rankSets,
          reps: templates[index].reps + rankReps,
          duration: ((durationMinutes - 5) * 60 / templates.length).round(),
          intensity: intensity,
        ),
    ];

    return WorkoutPlan(
      id: DateTime.now().millisecondsSinceEpoch,
      title: '$split · ${rank.label} Program',
      exercises: exercises,
      difficulty: intensity,
    );
  }

  static String _exerciseNameForTier(
    String split,
    String defaultName,
    int exerciseIndex,
    FitnessRank rank,
  ) {
    if (exerciseIndex != 0) return defaultName;
    final variants = switch (split) {
      'Push' => const [
        'Incline push-up',
        'Dumbbell chest press',
        'Barbell bench press',
        'Paused bench press',
        'Tempo bench press',
      ],
      'Pull' => const [
        'Resistance-band row',
        'Lat pulldown',
        'Seated cable row',
        'Weighted pull-up',
        'Tempo barbell row',
      ],
      'Legs' || 'Leg Day' => const [
        'Box squat',
        'Goblet squat',
        'Front squat',
        'Bulgarian split squat',
        'Tempo front squat',
      ],
      'Chest Day' => const [
        'Wall push-up',
        'Incline dumbbell press',
        'Bench press',
        'Paused bench press',
        'Tempo bench press',
      ],
      'Upper Body' => const [
        'Incline push-up',
        'Dumbbell press',
        'Barbell press',
        'Paused press',
        'Tempo press',
      ],
      _ => const <String>[],
    };
    return variants.isEmpty ? defaultName : variants[rank.index];
  }

  static List<_ExerciseTemplate> _templatesFor(String split) {
    switch (split) {
      case 'Push':
        return const [
          _ExerciseTemplate('Bench press', 'Chest', 3, 10),
          _ExerciseTemplate('Dumbbell shoulder press', 'Front Delts', 3, 10),
          _ExerciseTemplate('Triceps extension', 'Triceps', 3, 12),
        ];
      case 'Pull':
        return const [
          _ExerciseTemplate('Lat pulldown', 'Lats', 3, 10),
          _ExerciseTemplate('Seated row', 'Lower Back', 3, 10),
          _ExerciseTemplate('Biceps curl', 'Biceps', 3, 12),
        ];
      case 'Legs':
      case 'Leg Day':
        return const [
          _ExerciseTemplate('Goblet squat', 'Quads', 3, 10),
          _ExerciseTemplate('Romanian deadlift', 'Hamstrings', 3, 10),
          _ExerciseTemplate('Glute bridge', 'Glutes', 3, 12),
          _ExerciseTemplate('Calf raise', 'Calves', 3, 15),
        ];
      case 'Chest Day':
      case 'Chest':
        return const [
          _ExerciseTemplate('Bench press', 'Chest', 3, 10),
          _ExerciseTemplate('Incline dumbbell press', 'Chest', 3, 10),
          _ExerciseTemplate('Push-up', 'Chest', 3, 12),
        ];
      case 'Upper Body':
        return const [
          _ExerciseTemplate('Dumbbell press', 'Chest', 3, 10),
          _ExerciseTemplate('Seated row', 'Lats', 3, 10),
          _ExerciseTemplate('Lateral raise', 'Front Delts', 3, 12),
          _ExerciseTemplate('Biceps curl', 'Biceps', 3, 12),
        ];
      case 'Abs':
      case 'Obliques':
      case 'Abs/Obliques':
        return [
          _ExerciseTemplate('Controlled crunch', split, 3, 12),
          _ExerciseTemplate('Dead bug', split, 3, 10),
          _ExerciseTemplate('Side plank', split, 3, 30),
        ];
      case 'Front Delts':
        return const [
          _ExerciseTemplate('Dumbbell shoulder press', 'Front Delts', 3, 10),
          _ExerciseTemplate('Front raise', 'Front Delts', 3, 12),
        ];
      case 'Biceps':
        return const [
          _ExerciseTemplate('Dumbbell curl', 'Biceps', 3, 12),
          _ExerciseTemplate('Hammer curl', 'Biceps', 3, 10),
        ];
      case 'Forearms':
        return const [
          _ExerciseTemplate('Wrist curl', 'Forearms', 3, 12),
          _ExerciseTemplate('Reverse wrist curl', 'Forearms', 3, 12),
        ];
      case 'Traps':
      case 'Rear Delts':
      case 'Lats':
      case 'Lower Back':
      case 'Triceps':
      case 'Glutes':
      case 'Hamstrings':
      case 'Calves':
      case 'Quads':
        return [
          _ExerciseTemplate('Focused strength set', split, 3, 10),
          _ExerciseTemplate('Controlled accessory set', split, 3, 12),
        ];
      default:
        return const [
          _ExerciseTemplate('Bodyweight squat', 'Quads', 3, 10),
          _ExerciseTemplate('Push-up', 'Chest', 3, 10),
          _ExerciseTemplate('Seated row', 'Lats', 3, 10),
        ];
    }
  }
}

class _ExerciseTemplate {
  const _ExerciseTemplate(this.name, this.muscleGroup, this.sets, this.reps);

  final String name;
  final String muscleGroup;
  final int sets;
  final int reps;
}
