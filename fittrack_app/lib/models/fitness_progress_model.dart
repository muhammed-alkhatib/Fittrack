enum FitnessRank {
  bronze,
  silver,
  gold,
  platinum,
  diamond;

  String get label => switch (this) {
    FitnessRank.bronze => 'Bronze',
    FitnessRank.silver => 'Silver',
    FitnessRank.gold => 'Gold',
    FitnessRank.platinum => 'Platinum',
    FitnessRank.diamond => 'Diamond',
  };

  FitnessRank get next =>
      FitnessRank.values[(index + 1)
          .clamp(0, FitnessRank.values.length - 1)
          .toInt()];

  static FitnessRank fromIndex(int index) {
    if (index < 0 || index >= FitnessRank.values.length) {
      throw RangeError.range(index, 0, FitnessRank.values.length - 1, 'index');
    }
    return FitnessRank.values[index];
  }
}

class FitnessProgressModel {
  const FitnessProgressModel({
    this.weightKg,
    this.heightCm,
    this.fitnessGoal = 'Maintenance',
    this.dailyCalorieTarget = 2000,
    this.dailyProteinTarget = 150,
    this.distanceUnit = 'km',
    this.weightUnit = 'kg',
    this.apiEndpoint = 'http://localhost:8000',
    this.totalXp = 0,
    this.rankIndex = 0,
    this.currentProgramDay = 1,
    this.completedCycles = 0,
    this.completedWorkouts = 0,
    this.currentStreak = 0,
    this.lastProgramDate,
    this.lastWorkoutDate,
    this.chestWorkoutCount = 0,
    this.legWorkoutCount = 0,
    this.nutritionLoggedDates = const [],
    this.unlockedMedalIds = const [],
  });

  static const schemaVersion = 1;

  final double? weightKg;
  final double? heightCm;
  final String fitnessGoal;
  final int dailyCalorieTarget;
  final double dailyProteinTarget;
  final String distanceUnit;
  final String weightUnit;
  final String apiEndpoint;
  final int totalXp;
  final int rankIndex;
  final int currentProgramDay;
  final int completedCycles;
  final int completedWorkouts;
  final int currentStreak;
  final String? lastProgramDate;
  final String? lastWorkoutDate;
  final int chestWorkoutCount;
  final int legWorkoutCount;
  final List<String> nutritionLoggedDates;
  final List<String> unlockedMedalIds;

  int get level => totalXp ~/ 500 + 1;
  FitnessRank get rank => FitnessRank.fromIndex(rankIndex);
  double get levelProgress => (totalXp % 500) / 500;

  FitnessProgressModel copyWith({
    double? weightKg,
    double? heightCm,
    String? fitnessGoal,
    int? dailyCalorieTarget,
    double? dailyProteinTarget,
    String? distanceUnit,
    String? weightUnit,
    String? apiEndpoint,
    int? totalXp,
    int? rankIndex,
    int? currentProgramDay,
    int? completedCycles,
    int? completedWorkouts,
    int? currentStreak,
    String? lastProgramDate,
    String? lastWorkoutDate,
    int? chestWorkoutCount,
    int? legWorkoutCount,
    List<String>? nutritionLoggedDates,
    List<String>? unlockedMedalIds,
  }) => FitnessProgressModel(
    weightKg: weightKg ?? this.weightKg,
    heightCm: heightCm ?? this.heightCm,
    fitnessGoal: fitnessGoal ?? this.fitnessGoal,
    dailyCalorieTarget: dailyCalorieTarget ?? this.dailyCalorieTarget,
    dailyProteinTarget: dailyProteinTarget ?? this.dailyProteinTarget,
    distanceUnit: distanceUnit ?? this.distanceUnit,
    weightUnit: weightUnit ?? this.weightUnit,
    apiEndpoint: apiEndpoint ?? this.apiEndpoint,
    totalXp: totalXp ?? this.totalXp,
    rankIndex: rankIndex ?? this.rankIndex,
    currentProgramDay: currentProgramDay ?? this.currentProgramDay,
    completedCycles: completedCycles ?? this.completedCycles,
    completedWorkouts: completedWorkouts ?? this.completedWorkouts,
    currentStreak: currentStreak ?? this.currentStreak,
    lastProgramDate: lastProgramDate ?? this.lastProgramDate,
    lastWorkoutDate: lastWorkoutDate ?? this.lastWorkoutDate,
    chestWorkoutCount: chestWorkoutCount ?? this.chestWorkoutCount,
    legWorkoutCount: legWorkoutCount ?? this.legWorkoutCount,
    nutritionLoggedDates: nutritionLoggedDates ?? this.nutritionLoggedDates,
    unlockedMedalIds: unlockedMedalIds ?? this.unlockedMedalIds,
  );

  Map<String, Object?> toJson() => {
    'version': schemaVersion,
    'weightKg': weightKg,
    'heightCm': heightCm,
    'fitnessGoal': fitnessGoal,
    'dailyCalorieTarget': dailyCalorieTarget,
    'dailyProteinTarget': dailyProteinTarget,
    'distanceUnit': distanceUnit,
    'weightUnit': weightUnit,
    'apiEndpoint': apiEndpoint,
    'totalXp': totalXp,
    'rankIndex': rankIndex,
    'currentProgramDay': currentProgramDay,
    'completedCycles': completedCycles,
    'completedWorkouts': completedWorkouts,
    'currentStreak': currentStreak,
    'lastProgramDate': lastProgramDate,
    'lastWorkoutDate': lastWorkoutDate,
    'chestWorkoutCount': chestWorkoutCount,
    'legWorkoutCount': legWorkoutCount,
    'nutritionLoggedDates': nutritionLoggedDates,
    'unlockedMedalIds': unlockedMedalIds,
  };

  factory FitnessProgressModel.fromJson(Map<String, dynamic> json) {
    if (json['version'] != schemaVersion) {
      throw FormatException(
        'Unsupported local fitness data version: ${json['version']}.',
      );
    }
    final model = FitnessProgressModel(
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      heightCm: (json['heightCm'] as num?)?.toDouble(),
      fitnessGoal: json['fitnessGoal'] as String,
      dailyCalorieTarget: json['dailyCalorieTarget'] as int,
      dailyProteinTarget: (json['dailyProteinTarget'] as num).toDouble(),
      distanceUnit: json['distanceUnit'] as String,
      weightUnit: json['weightUnit'] as String,
      apiEndpoint: json['apiEndpoint'] as String,
      totalXp: json['totalXp'] as int,
      rankIndex: json['rankIndex'] as int,
      currentProgramDay: json['currentProgramDay'] as int,
      completedCycles: json['completedCycles'] as int,
      completedWorkouts: json['completedWorkouts'] as int? ?? 0,
      currentStreak: json['currentStreak'] as int,
      lastProgramDate: json['lastProgramDate'] as String?,
      lastWorkoutDate: json['lastWorkoutDate'] as String?,
      chestWorkoutCount: json['chestWorkoutCount'] as int,
      legWorkoutCount: json['legWorkoutCount'] as int,
      nutritionLoggedDates: _stringList(json['nutritionLoggedDates']),
      unlockedMedalIds: _stringList(json['unlockedMedalIds']),
    );
    model._validate();
    return model;
  }

  void _validate() {
    if (dailyCalorieTarget <= 0 ||
        dailyProteinTarget <= 0 ||
        totalXp < 0 ||
        completedCycles < 0 ||
        completedWorkouts < 0 ||
        currentStreak < 0 ||
        chestWorkoutCount < 0 ||
        legWorkoutCount < 0 ||
        currentProgramDay < 1 ||
        currentProgramDay > 28 ||
        rankIndex < 0 ||
        rankIndex >= FitnessRank.values.length) {
      throw const FormatException(
        'Saved fitness data contains invalid values.',
      );
    }
    if (!const {'km', 'mi'}.contains(distanceUnit) ||
        !const {'kg', 'lbs'}.contains(weightUnit) ||
        !const {'Bulking', 'Cutting', 'Maintenance'}.contains(fitnessGoal)) {
      throw const FormatException(
        'Saved fitness data contains unsupported preferences.',
      );
    }
  }

  static List<String> _stringList(Object? value) {
    if (value is! List || value.any((item) => item is! String)) {
      throw const FormatException(
        'Saved fitness data contains an invalid list.',
      );
    }
    return List<String>.unmodifiable(value.cast<String>());
  }
}
