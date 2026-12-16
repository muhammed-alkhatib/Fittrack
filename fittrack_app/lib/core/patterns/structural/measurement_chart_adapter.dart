import 'package:fl_chart/fl_chart.dart';
import '../../../models/body_measurement_model.dart';

enum ChartMetricFilter {
  all('Tümü'),
  weightOnly('Kilo (kg)'),
  bodyFatOnly('Yağ Oranı (%)');

  final String label;
  const ChartMetricFilter(this.label);
}

class ChartRenderData {
  final List<FlSpot> weightSpots;
  final List<FlSpot> bodyFatSpots;
  final List<String> dateLabels;
  final double minY;
  final double maxY;
  final double weightMin;
  final double weightMax;
  final double bodyFatMin;
  final double bodyFatMax;

  const ChartRenderData({
    required this.weightSpots,
    required this.bodyFatSpots,
    required this.dateLabels,
    required this.minY,
    required this.maxY,
    required this.weightMin,
    required this.weightMax,
    required this.bodyFatMin,
    required this.bodyFatMax,
  });
}

/// Structural Pattern: Adapter Pattern for adapting domain MeasurementEntry
/// list into fl_chart compatible data models and calculated axis boundaries.
class MeasurementChartAdapter {
  const MeasurementChartAdapter();

  ChartRenderData adapt({
    required List<MeasurementEntry> entries,
    required ChartMetricFilter filter,
  }) {
    if (entries.isEmpty) {
      return const ChartRenderData(
        weightSpots: [],
        bodyFatSpots: [],
        dateLabels: [],
        minY: 0,
        maxY: 100,
        weightMin: 0,
        weightMax: 100,
        bodyFatMin: 0,
        bodyFatMax: 100,
      );
    }

    // Sort chronologically
    final sorted = List<MeasurementEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final weightSpots = <FlSpot>[];
    final bodyFatSpots = <FlSpot>[];
    final dateLabels = <String>[];

    double minWeight = double.infinity;
    double maxWeight = -double.infinity;
    double minBf = double.infinity;
    double maxBf = -double.infinity;

    for (int i = 0; i < sorted.length; i++) {
      final item = sorted[i];
      final w = item.weightKg;
      final bf = item.bodyFatPercentage;

      if (w < minWeight) minWeight = w;
      if (w > maxWeight) maxWeight = w;
      if (bf < minBf) minBf = bf;
      if (bf > maxBf) maxBf = bf;

      weightSpots.add(FlSpot(i.toDouble(), w));
      bodyFatSpots.add(FlSpot(i.toDouble(), bf));

      final label = '${item.date.day}/${item.date.month}';
      dateLabels.add(label);
    }

    if (minWeight == double.infinity) minWeight = 60;
    if (maxWeight == -double.infinity) maxWeight = 80;
    if (minBf == double.infinity) minBf = 10;
    if (maxBf == -double.infinity) maxBf = 25;

    // Determine Y range based on selected filter to prevent collision & compressed axes
    double minY;
    double maxY;

    switch (filter) {
      case ChartMetricFilter.weightOnly:
        minY = (minWeight - 3).clamp(0, 300).toDouble();
        maxY = (maxWeight + 3).toDouble();
        break;
      case ChartMetricFilter.bodyFatOnly:
        minY = (minBf - 2).clamp(0, 60).toDouble();
        maxY = (maxBf + 2).toDouble();
        break;
      case ChartMetricFilter.all:
        // Combined mode: give comfortable bounds
        final globalMin = minWeight < minBf ? minWeight : minBf;
        final globalMax = maxWeight > maxBf ? maxWeight : maxBf;
        minY = (globalMin - 5).clamp(0, 300).toDouble();
        maxY = (globalMax + 5).toDouble();
        break;
    }

    if (minY >= maxY) {
      maxY = minY + 10;
    }

    return ChartRenderData(
      weightSpots: weightSpots,
      bodyFatSpots: bodyFatSpots,
      dateLabels: dateLabels,
      minY: minY,
      maxY: maxY,
      weightMin: minWeight,
      weightMax: maxWeight,
      bodyFatMin: minBf,
      bodyFatMax: maxBf,
    );
  }
}
