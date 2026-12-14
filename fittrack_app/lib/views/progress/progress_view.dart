import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/fitness_progress_model.dart';
import '../../providers/nutrition_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/run_provider.dart';
import '../../providers/workout_provider.dart';
import '../widgets/flat_vector_icon.dart';

class ProgressView extends StatelessWidget {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body:
          Consumer4<
            NutritionProvider,
            WorkoutProvider,
            RunProvider,
            ProgressProvider
          >(
            builder: (context, nutrition, workout, run, settings, _) {
              final calories =
                  (nutrition.summary['calories'] as num?)?.toInt() ?? 0;
              final protein =
                  (nutrition.summary['protein'] as num?)?.toDouble() ?? 0;
              final distance =
                  run.distanceMeters * settings.displayedRunDistanceFactor;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Profile & Settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _GamificationCard(progress: settings),
                  const SizedBox(height: 12),
                  if (settings.persistenceError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        settings.persistenceError!,
                        style: const TextStyle(color: AppColors.accentRed),
                      ),
                    ),
                  _profileCard(context, settings),
                  const SizedBox(height: 12),
                  _targetCard(context, settings),
                  const SizedBox(height: 12),
                  _unitsCard(context, settings),
                  const SizedBox(height: 12),
                  _ApiSettingsCard(provider: settings),
                  const SizedBox(height: 24),
                  Text('Today', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _ProgressRow(
                    icon: Icons.fitness_center,
                    label: 'Workouts saved',
                    value: '${workout.completedWorkouts}',
                  ),
                  _ProgressRow(
                    icon: Icons.directions_run,
                    label: 'Run distance',
                    value:
                        '${distance.toStringAsFixed(2)} ${settings.distanceUnit}',
                  ),
                  _ProgressRow(
                    icon: Icons.local_fire_department,
                    label: 'Calories logged',
                    value: '$calories kcal',
                  ),
                  _ProgressRow(
                    icon: Icons.egg_alt_outlined,
                    label: 'Protein logged',
                    value: '${protein.toStringAsFixed(0)} g',
                  ),
                  if (nutrition.error != null || run.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        nutrition.error ?? run.error!,
                        style: const TextStyle(color: AppColors.accentRed),
                      ),
                    ),
                ],
              );
            },
          ),
    );
  }

  Widget _profileCard(BuildContext context, ProgressProvider settings) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Body metrics', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _EditableMetric(
            label: 'Weight',
            value: settings.displayedWeight?.toStringAsFixed(1) ?? 'Not set',
            unit: settings.displayedWeight == null ? '' : settings.weightUnit,
            onTap: () async {
              final value = await _showNumberDialog(
                context,
                title: 'Weight (${settings.weightUnit})',
                initialValue: settings.displayedWeight,
              );
              if (value != null) settings.setWeight(value);
            },
          ),
          _EditableMetric(
            label: 'Height',
            value: settings.heightCm?.toStringAsFixed(0) ?? 'Not set',
            unit: settings.heightCm == null ? '' : 'cm',
            onTap: () async {
              final value = await _showNumberDialog(
                context,
                title: 'Height (cm)',
                initialValue: settings.heightCm,
                allowDecimal: false,
              );
              if (value != null) settings.setHeight(value);
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: settings.fitnessGoal,
            decoration: const InputDecoration(labelText: 'Fitness goal'),
            items: ProgressProvider.fitnessGoals
                .map((goal) => DropdownMenuItem(value: goal, child: Text(goal)))
                .toList(),
            onChanged: (goal) {
              if (goal != null) settings.setFitnessGoal(goal);
            },
          ),
        ],
      ),
    ),
  );

  Widget _targetCard(BuildContext context, ProgressProvider settings) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily targets', style: Theme.of(context).textTheme.titleMedium),
          _EditableMetric(
            label: 'Calories',
            value: '${settings.dailyCalorieTarget}',
            unit: 'kcal',
            onTap: () async {
              final value = await _showNumberDialog(
                context,
                title: 'Daily calorie target',
                initialValue: settings.dailyCalorieTarget.toDouble(),
                allowDecimal: false,
              );
              if (value != null) {
                settings.setDailyCalorieTarget(value.toInt());
              }
            },
          ),
          _EditableMetric(
            label: 'Protein',
            value: settings.dailyProteinTarget.toStringAsFixed(0),
            unit: 'g',
            onTap: () async {
              final value = await _showNumberDialog(
                context,
                title: 'Daily protein target (g)',
                initialValue: settings.dailyProteinTarget,
              );
              if (value != null) settings.setDailyProteinTarget(value);
            },
          ),
        ],
      ),
    ),
  );

  Widget _unitsCard(BuildContext context, ProgressProvider settings) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Units', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _UnitSelector(
            label: 'Distance',
            selected: settings.distanceUnit,
            options: const ['km', 'mi'],
            onChanged: settings.setDistanceUnit,
          ),
          const SizedBox(height: 12),
          _UnitSelector(
            label: 'Weight',
            selected: settings.weightUnit,
            options: const ['kg', 'lbs'],
            onChanged: settings.setWeightUnit,
          ),
        ],
      ),
    ),
  );

  Future<double?> _showNumberDialog(
    BuildContext context, {
    required String title,
    required double? initialValue,
    bool allowDecimal = true,
  }) {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(
      text: initialValue == null ? '' : '$initialValue',
    );

    return showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: allowDecimal,
            ),
            decoration: const InputDecoration(labelText: 'Value'),
            validator: (value) {
              final parsed = double.tryParse(value ?? '');
              if (parsed == null || !parsed.isFinite || parsed <= 0) {
                return 'Enter a value greater than zero.';
              }
              if (!allowDecimal && parsed % 1 != 0) {
                return 'Enter a whole number.';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(double.parse(controller.text));
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(double.parse(controller.text));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}

class _GamificationCard extends StatelessWidget {
  const _GamificationCard({required this.progress});

  final ProgressProvider progress;

  static const _medals = [
    _MedalDefinition(
      id: 'leg_day_master',
      title: 'Leg Day Master',
      detail: '5 leg sessions',
      color: Color(0xFFFF9F43),
    ),
    _MedalDefinition(
      id: 'seven_day_streak',
      title: '7-Day Streak',
      detail: '7 active days in a row',
      color: Color(0xFFFF6B61),
    ),
    _MedalDefinition(
      id: '28_day_finisher',
      title: '28-Day Finisher',
      detail: 'Complete one full cycle',
      color: Color(0xFF8BB9E8),
    ),
    _MedalDefinition(
      id: 'chest_crusher',
      title: 'Chest Crusher',
      detail: '5 chest sessions',
      color: Color(0xFFD58A54),
    ),
    _MedalDefinition(
      id: 'nutrition_tracker',
      title: 'Nutrition Tracker',
      detail: 'Log meals on 7 days',
      color: Color(0xFF75C96B),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.unlockedMedalIds.toSet();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FlatVectorIcon(
                  type: FlatIconType.medal,
                  size: 52,
                  color: _rankColor(progress.rank),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Level ${progress.level} · ${progress.rank.label}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${progress.totalXp} XP · '
                        '${progress.currentStreak}-day streak',
                        style: const TextStyle(color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.state.levelProgress,
                minHeight: 8,
                backgroundColor: AppColors.primaryBackground,
                color: AppColors.accentLime,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${progress.totalXp % 500} / 500 XP to next level',
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Text('Achievements', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.45,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final medal in _medals)
                  _MedalTile(
                    medal: medal,
                    unlocked: unlocked.contains(medal.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _rankColor(FitnessRank rank) => switch (rank) {
    FitnessRank.bronze => const Color(0xFFCD7F32),
    FitnessRank.silver => const Color(0xFFC0C0C0),
    FitnessRank.gold => const Color(0xFFFFC857),
    FitnessRank.platinum => const Color(0xFF82D4D4),
    FitnessRank.diamond => const Color(0xFF8BB9E8),
  };
}

class _MedalDefinition {
  const _MedalDefinition({
    required this.id,
    required this.title,
    required this.detail,
    required this.color,
  });

  final String id;
  final String title;
  final String detail;
  final Color color;
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({required this.medal, required this.unlocked});

  final _MedalDefinition medal;
  final bool unlocked;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.primaryBackground,
      borderRadius: BorderRadius.circular(12),
    ),
    padding: const EdgeInsets.all(8),
    child: Row(
      children: [
        FlatVectorIcon(
          type: FlatIconType.medal,
          size: 38,
          color: medal.color,
          locked: !unlocked,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                medal.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                unlocked ? 'Unlocked' : medal.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EditableMetric extends StatelessWidget {
  const _EditableMetric({
    required this.label,
    required this.value,
    required this.unit,
    required this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(unit.isEmpty ? value : '$value $unit'),
    trailing: const Icon(Icons.edit_outlined, color: AppColors.mutedText),
    onTap: onTap,
  );
}

class _UnitSelector extends StatelessWidget {
  const _UnitSelector({
    required this.label,
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String selected;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      SegmentedButton<String>(
        segments: options
            .map(
              (option) =>
                  ButtonSegment<String>(value: option, label: Text(option)),
            )
            .toList(),
        selected: {selected},
        showSelectedIcon: false,
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.accentLime
                : AppColors.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.primaryBackground
                : AppColors.primaryText,
          ),
        ),
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    ],
  );
}

class _ApiSettingsCard extends StatefulWidget {
  const _ApiSettingsCard({required this.provider});

  final ProgressProvider provider;

  @override
  State<_ApiSettingsCard> createState() => _ApiSettingsCardState();
}

class _ApiSettingsCardState extends State<_ApiSettingsCard> {
  late final TextEditingController _endpointController;
  late String _lastEndpoint;
  String? _endpointError;

  @override
  void initState() {
    super.initState();
    _endpointController = TextEditingController(
      text: widget.provider.apiEndpoint,
    );
    _lastEndpoint = widget.provider.apiEndpoint;
  }

  @override
  void didUpdateWidget(covariant _ApiSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final endpoint = widget.provider.apiEndpoint;
    if (endpoint != _lastEndpoint) {
      _endpointController.text = endpoint;
      _lastEndpoint = endpoint;
    }
  }

  @override
  void dispose() {
    _endpointController.dispose();
    super.dispose();
  }

  Future<void> _applyAndCheck() async {
    try {
      widget.provider.updateApiEndpoint(_endpointController.text);
      setState(() => _endpointError = null);
      await widget.provider.checkApiConnection();
    } on FormatException catch (exception) {
      setState(() => _endpointError = exception.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'API connection',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _endpointController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'API endpoint',
              hintText: 'https://api.example.com',
            ),
          ),
          if (_endpointError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _endpointError!,
                style: const TextStyle(color: AppColors.accentRed),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.provider.apiStatusMessage ?? 'Not checked',
                  style: TextStyle(
                    color: widget.provider.isApiConnected == true
                        ? AppColors.accentLime
                        : widget.provider.isApiConnected == false
                        ? AppColors.accentRed
                        : AppColors.mutedText,
                  ),
                ),
              ),
              FilledButton(
                onPressed: widget.provider.isCheckingConnection
                    ? null
                    : _applyAndCheck,
                child: widget.provider.isCheckingConnection
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Apply & Check'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: AppColors.accentLime),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
  );
}
