import 'package:latlong2/latlong.dart';

import '../../../models/run_route_model.dart';

/// Structural Decorator Pattern base class wrapping [RunRouteModel].
///
/// Educational note:
/// Just like `MealDecorator` adds runtime nutrition metrics without modifying
/// `MealModel`, `RunDecorator` extends `RunRouteModel` with derived physiological
/// analytics (calories burned, intensity classification) dynamically at runtime.
abstract class RunDecorator implements RunRouteModel {
  RunDecorator(this._decoratedRun);

  final RunRouteModel _decoratedRun;

  @override
  int get id => _decoratedRun.id;

  @override
  int? get userId => _decoratedRun.userId;

  @override
  List<LatLng> get path => _decoratedRun.path;

  @override
  double get distanceKm => _decoratedRun.distanceKm;

  @override
  double get avgPace => _decoratedRun.avgPace;

  @override
  Duration get duration => _decoratedRun.duration;

  @override
  DateTime get createdAt => _decoratedRun.createdAt;

  @override
  Map<String, dynamic> toJson() => _decoratedRun.toJson();
}

/// Concrete Decorator that computes burned calories (kcal) and pace intensity
/// from the runner's body weight, distance, and pace.
class CalorieBurnRunDecorator extends RunDecorator {
  CalorieBurnRunDecorator(super.run, {double? weightKg})
    : weightKg = (weightKg != null && weightKg > 0) ? weightKg : 75.0;

  final double weightKg;

  /// Calculates estimated calories burned for walking or running.
  /// Walking (~pace > 9.5 min/km) uses ~0.78 kcal/kg/km; running uses ~1.036.
  static int calculateCalories({
    required double distanceKm,
    required double weightKg,
    double avgPaceMinPerKm = 7.0,
  }) {
    if (distanceKm <= 0) return 0;
    final safeWeight = weightKg > 0 ? weightKg : 75.0;
    final isWalking = avgPaceMinPerKm >= 9.5;
    final multiplier = isWalking ? 0.78 : 1.036;
    return (safeWeight * distanceKm * multiplier).round();
  }

  int get estimatedCalories => calculateCalories(
    distanceKm: distanceKm,
    weightKg: weightKg,
    avgPaceMinPerKm: avgPace,
  );

  String get activityLabel {
    if (avgPace <= 0) return 'Koşu';
    if (avgPace >= 9.5) return 'Yürüyüş';
    if (avgPace >= 6.5) return 'Tempolu Koşu';
    return 'Hızlı Koşu';
  }
}
