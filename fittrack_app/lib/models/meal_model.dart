/// Domain model representing a single logged meal.
///
/// Educational note:
/// Separating `toJson()` (for the FastAPI REST payload) from `toStorageJson()`
/// (for local `SharedPreferences` persistence) keeps backend compatibility intact
/// while preserving timestamps (`loggedAt`) offline.
class MealModel {
  final int? id;
  final int? userId;
  final String name;
  final String mealType;
  final int calories;
  final double protein;
  final DateTime loggedAt;

  MealModel({
    this.id,
    this.userId,
    required this.name,
    required this.mealType,
    required this.calories,
    required this.protein,
    required this.loggedAt,
  });

  factory MealModel.fromJson(Map<String, dynamic> json) {
    return MealModel(
      id: (json['id'] as num?)?.toInt(),
      userId: (json['user_id'] ?? json['userId'] as num?)?.toInt(),
      name: json['name']?.toString() ?? '',
      mealType: (json['meal_type'] ?? json['mealType'] ?? 'Breakfast')
          .toString(),
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      loggedAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['loggedAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }

  /// Payload shape expected by FastAPI `POST /meals`.
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'meal_type': mealType,
      'calories': calories,
      'protein': protein,
    };
  }

  /// Full local snapshot including `id` and `loggedAt` for offline per-day history.
  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'meal_type': mealType,
      'calories': calories,
      'protein': protein,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }
}
