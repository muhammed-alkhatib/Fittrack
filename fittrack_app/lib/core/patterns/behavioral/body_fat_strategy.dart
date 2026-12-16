import '../../../models/body_measurement_model.dart';

/// Behavioral Pattern: Strategy Pattern for calculating Body Fat Percentage.
///
/// This allows switching or extending different formulas (e.g., Deurenberg,
/// US Navy, Gallagher) cleanly without touching UI code.
abstract class BodyFatStrategy {
  double calculateBodyFat({
    required double weightKg,
    required double heightCm,
    required int age,
    required UserGender gender,
  });

  String getCategory(double bodyFatPercentage, UserGender gender);
}

/// Standard Deurenberg Formula strategy implementation.
/// Body Fat % = (1.20 * BMI) + (0.23 * Age) - (10.8 * GenderFactor) - 5.4
/// Where GenderFactor is 1 for males and 0 for females.
class DeurenbergBodyFatStrategy implements BodyFatStrategy {
  const DeurenbergBodyFatStrategy();

  @override
  double calculateBodyFat({
    required double weightKg,
    required double heightCm,
    required int age,
    required UserGender gender,
  }) {
    if (heightCm <= 0 || weightKg <= 0 || age <= 0) return 0.0;

    final heightM = heightCm / 100.0;
    final bmi = weightKg / (heightM * heightM);
    final genderFactor = gender == UserGender.male ? 1.0 : 0.0;

    final bf = (1.20 * bmi) + (0.23 * age) - (10.8 * genderFactor) - 5.4;
    // Clamp to realistic physiological bounds
    return double.parse(bf.clamp(3.0, 55.0).toStringAsFixed(1));
  }

  @override
  String getCategory(double bodyFatPercentage, UserGender gender) {
    if (gender == UserGender.male) {
      if (bodyFatPercentage < 6) return 'Temel Yağ';
      if (bodyFatPercentage <= 13) return 'Atletik';
      if (bodyFatPercentage <= 17) return 'Fit';
      if (bodyFatPercentage <= 24) return 'Ortalama';
      return 'Yüksek';
    } else {
      if (bodyFatPercentage < 14) return 'Temel Yağ';
      if (bodyFatPercentage <= 20) return 'Atletik';
      if (bodyFatPercentage <= 24) return 'Fit';
      if (bodyFatPercentage <= 31) return 'Ortalama';
      return 'Yüksek';
    }
  }
}
