import 'meal_model.dart';

/// Represents a complete single-day nutrition log keyed by `YYYY-MM-DD`.
///
/// Educational note:
/// Grouping meals and the daily sticky note (`note`) inside a per-day record
/// allows the UI to switch between days or render a chronological day-by-day
/// history list without mutating or mixing data across dates.
class DailyNutritionLog {
  const DailyNutritionLog({
    required this.dateKey,
    this.meals = const [],
    this.note = '',
  });

  /// Date identifier formatted strictly as `YYYY-MM-DD`.
  final String dateKey;
  final List<MealModel> meals;
  final String note;

  int get totalCalories =>
      meals.fold<int>(0, (sum, meal) => sum + meal.calories);

  double get totalProtein =>
      meals.fold<double>(0, (sum, meal) => sum + meal.protein);

  bool get hasActivity => meals.isNotEmpty || note.trim().isNotEmpty;

  DailyNutritionLog copyWith({
    String? dateKey,
    List<MealModel>? meals,
    String? note,
  }) => DailyNutritionLog(
    dateKey: dateKey ?? this.dateKey,
    meals: meals ?? this.meals,
    note: note ?? this.note,
  );

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'note': note,
    'meals': meals.map((meal) => meal.toStorageJson()).toList(),
  };

  factory DailyNutritionLog.fromJson(Map<String, dynamic> json) {
    final rawMeals = json['meals'] as List<dynamic>? ?? const [];
    return DailyNutritionLog(
      dateKey: json['dateKey']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      meals: rawMeals
          .map(
            (item) => MealModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}
