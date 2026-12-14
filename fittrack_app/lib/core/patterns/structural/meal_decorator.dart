import '../../../models/meal_model.dart';

abstract class MealDecorator implements MealModel {
  final MealModel _decoratedMeal;

  MealDecorator(this._decoratedMeal);

  @override
  int? get id => _decoratedMeal.id;
  @override
  int? get userId => _decoratedMeal.userId;
  @override
  String get name => _decoratedMeal.name;
  @override
  String get mealType => _decoratedMeal.mealType;
  @override
  int get calories => _decoratedMeal.calories;
  @override
  double get protein => _decoratedMeal.protein;
  @override
  DateTime get loggedAt => _decoratedMeal.loggedAt;
  @override
  Map<String, dynamic> toJson() => _decoratedMeal.toJson();
  @override
  Map<String, dynamic> toStorageJson() => _decoratedMeal.toStorageJson();
}

class ProteinBonusDecorator extends MealDecorator {
  ProteinBonusDecorator(super.meal);

  double get adjustedProtein => protein * 1.1; // مثال: إضافة 10% بونص للبروتين
}
