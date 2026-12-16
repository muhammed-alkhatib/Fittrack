import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/patterns/structural/measurement_chart_adapter.dart';
import '../../../models/body_measurement_model.dart';
import '../../../services/profile_service.dart';

class DualMetricChart extends StatefulWidget {
  const DualMetricChart({
    super.key,
    required this.history,
    required this.onMeasurementAdded,
  });

  final List<MeasurementEntry> history;
  final VoidCallback onMeasurementAdded;

  @override
  State<DualMetricChart> createState() => _DualMetricChartState();
}

class _DualMetricChartState extends State<DualMetricChart> {
  ChartMetricFilter _filter = ChartMetricFilter.all;

  void _showAddMeasurementDialog() {
    final formKey = GlobalKey<FormState>();
    final weightCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Yeni Ölçüm Ekle', style: TextStyle(fontSize: 16)),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: weightCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Bugünkü Kilo (kg)'),
            validator: (value) {
              final weight = double.tryParse(
                (value ?? '').trim().replaceAll(',', '.'),
              );
              return weight == null || !weight.isFinite || weight <= 0
                  ? 'Lütfen geçerli bir kilo girin.'
                  : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final w = double.parse(
                weightCtrl.text.trim().replaceAll(',', '.'),
              );
              try {
                await ProfileService().addMeasurement(
                  weightKg: w,
                  date: DateTime.now(),
                );
                if (!mounted || !ctx.mounted) return;
                widget.onMeasurementAdded();
                Navigator.of(ctx).pop();
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Ölçüm kaydedilemedi: $error')),
                );
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ).whenComplete(weightCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    const adapter = MeasurementChartAdapter();
    final chartData = adapter.adapt(entries: widget.history, filter: _filter);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.clayBorder),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kilo ve Yağ Oranı Değişimi',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppColors.accentLime,
                  size: 20,
                ),
                onPressed: _showAddMeasurementDialog,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: ChartMetricFilter.values.map((f) {
              final isSelected = _filter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    f.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? AppColors.primaryBackground
                          : AppColors.primaryText,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.accentLime,
                  onSelected: (sel) {
                    if (sel) setState(() => _filter = f);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minY: chartData.minY,
                maxY: chartData.maxY,
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < chartData.dateLabels.length) {
                          return Text(
                            chartData.dateLabels[idx],
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.mutedText,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  if (_filter != ChartMetricFilter.bodyFatOnly)
                    LineChartBarData(
                      spots: chartData.weightSpots,
                      isCurved: true,
                      color: AppColors.accentLime,
                      barWidth: 3,
                    ),
                  if (_filter != ChartMetricFilter.weightOnly)
                    LineChartBarData(
                      spots: chartData.bodyFatSpots,
                      isCurved: true,
                      color: AppColors.accentRed,
                      barWidth: 3,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
