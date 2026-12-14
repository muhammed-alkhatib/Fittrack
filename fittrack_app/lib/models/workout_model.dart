/// Interactive per-set tracking entry for an exercise in a live workout.
class WorkoutSetLog {
  const WorkoutSetLog({
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.completed = false,
  });

  final int setNumber;
  final double weightKg;
  final int reps;
  final bool completed;

  WorkoutSetLog copyWith({
    int? setNumber,
    double? weightKg,
    int? reps,
    bool? completed,
  }) => WorkoutSetLog(
    setNumber: setNumber ?? this.setNumber,
    weightKg: weightKg ?? this.weightKg,
    reps: reps ?? this.reps,
    completed: completed ?? this.completed,
  );

  Map<String, dynamic> toJson() => {
    'setNumber': setNumber,
    'weightKg': weightKg,
    'reps': reps,
    'completed': completed,
  };
}

class Exercise {
  final int id;
  final String name;
  final String muscleGroup;
  final int sets;
  final int reps;
  final int duration; // in seconds
  final bool isWarmUp;
  final String intensity;

  Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.duration,
    this.isWarmUp = false,
    this.intensity = 'Moderate',
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'],
      name: json['name'],
      muscleGroup: json['muscleGroup'],
      sets: json['sets'],
      reps: json['reps'],
      duration: json['duration'],
      isWarmUp: json['isWarmUp'] ?? false,
      intensity: json['intensity'] ?? 'Moderate',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'muscleGroup': muscleGroup,
      'sets': sets,
      'reps': reps,
      'duration': duration,
      'isWarmUp': isWarmUp,
      'intensity': intensity,
    };
  }
}

class WorkoutPlan {
  final int id;
  final String title;
  final List<Exercise> exercises;
  final String difficulty;

  WorkoutPlan({
    required this.id,
    required this.title,
    required this.exercises,
    required this.difficulty,
  });

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) {
    return WorkoutPlan(
      id: json['id'],
      title: json['title'],
      exercises: (json['exercises'] as List)
          .map((e) => Exercise.fromJson(e))
          .toList(),
      difficulty: json['difficulty'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'exercises': exercises.map((e) => e.toJson()).toList(),
      'difficulty': difficulty,
    };
  }
}
