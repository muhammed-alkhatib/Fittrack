import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/workout_model.dart';
import '../../models/workout_program_model.dart';
import '../../painters/muscle_heatmap_painter.dart';
import '../../providers/progress_provider.dart';
import '../../providers/workout_provider.dart';
import '../widgets/clay_container.dart';
import '../widgets/flat_vector_icon.dart';

const _frontMuscles = [
  'Chest',
  'Front Delts',
  'Biceps',
  'Forearms',
  'Abs',
  'Obliques',
  'Quads',
];

const _backMuscles = [
  'Traps',
  'Rear Delts',
  'Lats',
  'Lower Back',
  'Triceps',
  'Glutes',
  'Hamstrings',
  'Calves',
];

/// Workouts (`Antrenmanlar`) screen featuring:
/// - Safe responsive Claymorphism layout division (desktop 2-column & mobile stack)
/// - Synchronized Front/Back anatomical silhouette (`MuscleHeatmapPainter`)
/// - Muscle/color legend synced to selected focus, active workout, and completed sets
/// - Interactive set-by-set weight (kg), reps, and completion logging
class WorkoutsView extends StatefulWidget {
  const WorkoutsView({super.key});

  @override
  State<WorkoutsView> createState() => _WorkoutsViewState();
}

class _WorkoutsViewState extends State<WorkoutsView> {
  bool _isBackView = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_generateScheduledWorkout());
    });
  }

  Future<void> _generateScheduledWorkout() async {
    final progress = context.read<ProgressProvider>();
    await progress.ready;
    if (!mounted) return;
    final day = WorkoutProgramModel.dayAt(progress.currentProgramDay);
    if (!day.isRestDay) {
      await context.read<WorkoutProvider>().generateWorkout(day.split);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<WorkoutProvider, ProgressProvider>(
      builder: (context, provider, progress, _) {
        final programDay = WorkoutProgramModel.dayAt(
          progress.currentProgramDay,
        );
        final activeMuscles = provider.activeWorkoutMuscles;
        final completedMuscles = provider.completedWorkoutMuscles;
        final setVolume =
            provider.plan?.exercises
                .where(
                  (exercise) =>
                      !exercise.isWarmUp &&
                      (exercise.muscleGroup == provider.muscleGroup ||
                          activeMuscles.contains(exercise.muscleGroup)),
                )
                .fold<int>(0, (total, exercise) => total + exercise.sets) ??
            0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Antrenmanlar'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  tooltip: 'Antrenmanı yenile',
                  onPressed: provider.isLoading
                      ? null
                      : () => provider.generateWorkout(provider.muscleGroup),
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 880;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 28 : 16,
                      vertical: 16,
                    ),
                    children: [
                      _ProgramScheduleCard(
                        progress: progress,
                        onCompleteRecovery: () {
                          if (progress.completeRecoveryDay()) {
                            final nextDay = WorkoutProgramModel.dayAt(
                              progress.currentProgramDay,
                            );
                            if (!nextDay.isRestDay) {
                              provider.generateWorkout(nextDay.split);
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: _buildMuscleAndSplitColumn(
                                context,
                                provider,
                                activeMuscles,
                                completedMuscles,
                                setVolume,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 6,
                              child: _buildWorkoutPlanColumn(
                                context,
                                provider,
                                programDay,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildMuscleAndSplitColumn(
                          context,
                          provider,
                          activeMuscles,
                          completedMuscles,
                          setVolume,
                        ),
                        const SizedBox(height: 20),
                        _buildWorkoutPlanColumn(context, provider, programDay),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMuscleAndSplitColumn(
    BuildContext context,
    WorkoutProvider provider,
    Set<String> activeMuscles,
    Set<String> completedMuscles,
    int setVolume,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ClaySectionHeader(
          title: 'Hızlı Başlat',
          subtitle: 'Hedef bölgeyi veya bölünmüş programı seç',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: WorkoutProgramModel.quickStartSplits.map((split) {
            final selected = provider.muscleGroup == split;
            return ChoiceChip(
              label: Text(_splitDisplayName(split)),
              selected: selected,
              onSelected: (_) => provider.generateWorkout(split),
              selectedColor: AppColors.accentLime,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: selected
                    ? AppColors.primaryBackground
                    : AppColors.primaryText,
                fontWeight: FontWeight.w600,
              ),
              showCheckmark: false,
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _MuscleHeatmapCard(
          selectedMuscle: provider.muscleGroup,
          activeWorkoutMuscles: activeMuscles,
          completedMuscles: completedMuscles,
          setVolume: setVolume,
          isBackView: _isBackView,
          onViewChanged: (isBack) => setState(() => _isBackView = isBack),
          onSelected: provider.generateWorkout,
        ),
      ],
    );
  }

  Widget _buildWorkoutPlanColumn(
    BuildContext context,
    WorkoutProvider provider,
    WorkoutProgramDay programDay,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClaySectionHeader(
          title: programDay.isRestDay
              ? 'Dinlenme Günü'
              : 'Günün Planı · ${_splitDisplayName(programDay.title)}',
          subtitle: provider.plan == null
              ? null
              : '${_splitDisplayName(provider.muscleGroup)} · ${provider.completedSetsCount}/${provider.totalSetsCount} set tamamlandı',
          trailing: IconButton(
            tooltip: 'Planı yenile',
            onPressed: provider.isLoading
                ? null
                : () => provider.generateWorkout(provider.muscleGroup),
            icon: const Icon(Icons.refresh),
          ),
        ),
        const SizedBox(height: 10),
        if (programDay.isRestDay && provider.plan == null)
          const ClayContainer(
            padding: EdgeInsets.all(16),
            child: Text(
              'Bugün toparlanma günü. Dinlenebilir veya soldan hızlı bir program seçebilirsin.',
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
        if (provider.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClayContainer(
              color: AppColors.surfaceElevated,
              borderColor: AppColors.accentRed.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(12),
              child: Text(
                provider.error!,
                style: const TextStyle(color: AppColors.accentRed, fontSize: 13),
              ),
            ),
          ),
        if (provider.completionMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClayContainer(
              color: AppColors.surfaceElevated,
              borderColor: AppColors.accentLime.withValues(alpha: 0.6),
              accentGlow: AppColors.accentLime,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    color: AppColors.accentLime,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      provider.completionMessage!,
                      style: const TextStyle(
                        color: AppColors.accentLime,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (provider.isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (provider.plan != null) ...[
          ClayContainer(
            padding: const EdgeInsets.all(14),
            color: AppColors.surfaceElevated,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        provider.plan!.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfacePressed,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.clayBorder),
                      ),
                      child: Text(
                        '${provider.plan!.difficulty} · 45 dk',
                        style: const TextStyle(
                          color: AppColors.accentLime,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: provider.totalSetsCount == 0
                        ? 0
                        : provider.completedSetsCount / provider.totalSetsCount,
                    minHeight: 7,
                    color: AppColors.accentLime,
                    backgroundColor: AppColors.surfacePressed,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final exercise in provider.plan!.exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _InteractiveExerciseCard(
                exercise: exercise,
                setLogs: provider.setsForExercise(exercise.id),
                isCompleted: provider.isExerciseCompleted(exercise.id),
                onToggleSet: (setIndex) =>
                    provider.toggleSetCompleted(exercise.id, setIndex),
                onUpdateSet: (setIndex, weight, reps) => provider.updateSetLog(
                  exercise.id,
                  setIndex,
                  weightKg: weight,
                  reps: reps,
                ),
                onAddSet: () => provider.addSet(exercise.id),
                onRemoveSet: (setIndex) =>
                    provider.removeSet(exercise.id, setIndex),
              ),
            ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: provider.isSaving
                  ? null
                  : () async {
                      final saved = await provider.saveWorkout();
                      if (saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Harika iş! Antrenman tamamlandı (+100 XP).',
                            ),
                          ),
                        );
                      }
                    },
              icon: provider.isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: const Text('Antrenmanı Tamamla · +100 XP'),
            ),
          ),
        ],
      ],
    );
  }
}

class _InteractiveExerciseCard extends StatelessWidget {
  const _InteractiveExerciseCard({
    required this.exercise,
    required this.setLogs,
    required this.isCompleted,
    required this.onToggleSet,
    required this.onUpdateSet,
    required this.onAddSet,
    required this.onRemoveSet,
  });

  final Exercise exercise;
  final List<WorkoutSetLog> setLogs;
  final bool isCompleted;
  final ValueChanged<int> onToggleSet;
  final void Function(int setIndex, double? weightKg, int? reps) onUpdateSet;
  final VoidCallback onAddSet;
  final ValueChanged<int> onRemoveSet;

  @override
  Widget build(BuildContext context) {
    final completedCount = setLogs.where((s) => s.completed).length;
    return ClayContainer(
      padding: const EdgeInsets.all(14),
      borderColor: isCompleted
          ? AppColors.accentLime.withValues(alpha: 0.65)
          : AppColors.clayBorder,
      accentGlow: isCompleted ? AppColors.accentLime : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfacePressed,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.clayBorder),
                ),
                child: FlatVectorIcon(
                  type: exercise.isWarmUp
                      ? FlatIconType.workout
                      : _iconForMuscle(exercise.muscleGroup),
                  size: 34,
                  color: isCompleted
                      ? AppColors.accentLime
                      : AppColors.accentRed,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      exercise.isWarmUp
                          ? 'Isınma · ${exercise.duration ~/ 60} dk'
                          : '${_muscleDisplayName(exercise.muscleGroup)} · $completedCount/${setLogs.length} set',
                      style: TextStyle(
                        color: isCompleted
                            ? AppColors.accentLime
                            : AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Set ekle',
                onPressed: onAddSet,
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppColors.accentLime,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < setLogs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _SetLogRow(
                log: setLogs[i],
                canRemove: setLogs.length > 1,
                onToggle: () => onToggleSet(i),
                onEdit: () => _showEditSetDialog(context, i, setLogs[i]),
                onRemove: () => onRemoveSet(i),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showEditSetDialog(
    BuildContext context,
    int setIndex,
    WorkoutSetLog current,
  ) async {
    final formKey = GlobalKey<FormState>();
    final weightCtrl = TextEditingController(
      text: current.weightKg % 1 == 0
          ? current.weightKg.toStringAsFixed(0)
          : current.weightKg.toStringAsFixed(1),
    );
    final repsCtrl = TextEditingController(text: '${current.reps}');

    final result = await showDialog<(double, int)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('${exercise.name} · Set ${current.setNumber}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Ağırlık (kg)'),
                validator: (val) {
                  final parsed = double.tryParse(val ?? '');
                  if (parsed == null || parsed < 0) {
                    return '0 veya daha büyük bir sayı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: repsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tekrar (Reps)'),
                validator: (val) {
                  final parsed = int.tryParse(val ?? '');
                  if (parsed == null || parsed <= 0) {
                    return '1 veya daha büyük bir sayı girin';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, (
                  double.parse(weightCtrl.text),
                  int.parse(repsCtrl.text),
                ));
              }
            },
            child: const Text('Uygula'),
          ),
        ],
      ),
    );

    weightCtrl.dispose();
    repsCtrl.dispose();

    if (result != null) {
      onUpdateSet(setIndex, result.$1, result.$2);
    }
  }
}

class _SetLogRow extends StatelessWidget {
  const _SetLogRow({
    required this.log,
    required this.canRemove,
    required this.onToggle,
    required this.onEdit,
    required this.onRemove,
  });

  final WorkoutSetLog log;
  final bool canRemove;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: log.completed
            ? AppColors.accentLime.withValues(alpha: 0.12)
            : AppColors.surfacePressed,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: log.completed
              ? AppColors.accentLime.withValues(alpha: 0.5)
              : AppColors.clayBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: log.completed ? AppColors.accentLime : AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${log.setNumber}',
              style: TextStyle(
                color: log.completed
                    ? AppColors.primaryBackground
                    : AppColors.primaryText,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      log.weightKg == 0
                          ? 'Vücut ağırlığı'
                          : '${log.weightKg % 1 == 0 ? log.weightKg.toStringAsFixed(0) : log.weightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${log.reps} tekrar',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                    const Icon(
                      Icons.edit_outlined,
                      size: 14,
                      color: AppColors.mutedText,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (canRemove)
            IconButton(
              tooltip: 'Seti kaldır',
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(
                Icons.remove_circle_outline,
                size: 18,
                color: AppColors.mutedText,
              ),
            ),
          IconButton(
            tooltip: log.completed ? 'Tamamlandı' : 'Seti tamamla',
            visualDensity: VisualDensity.compact,
            onPressed: onToggle,
            icon: Icon(
              log.completed ? Icons.check_circle : Icons.radio_button_unchecked,
              color: log.completed ? AppColors.accentLime : AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramScheduleCard extends StatelessWidget {
  const _ProgramScheduleCard({
    required this.progress,
    required this.onCompleteRecovery,
  });

  final ProgressProvider progress;
  final VoidCallback onCompleteRecovery;

  @override
  Widget build(BuildContext context) {
    final activeDay = WorkoutProgramModel.dayAt(progress.currentProgramDay);
    return ClayContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FlatVectorIcon(
                type: FlatIconType.medal,
                size: 44,
                color: AppColors.accentLime,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '28 Günlük ${progress.rank.label} Programı',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Gün ${progress.currentProgramDay} / 28 · '
                      '${progress.completedCycles} döngü tamamlandı',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (
            var index = 0;
            index < WorkoutProgramModel.weeklySchedule.length;
            index++
          )
            _ScheduleRow(
              day: WorkoutProgramModel.weeklySchedule[index],
              isToday: index == (progress.currentProgramDay - 1) % 7,
            ),
          if (activeDay.isRestDay) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onCompleteRecovery,
              icon: const Icon(Icons.bedtime_outlined),
              label: const Text('Dinlenme gününü tamamla'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({required this.day, required this.isToday});

  final WorkoutProgramDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 58,
          child: Text(
            'Gün ${day.dayOfWeek}',
            style: TextStyle(
              color: isToday ? AppColors.accentLime : AppColors.mutedText,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _splitDisplayName(day.title),
                style: TextStyle(
                  color: isToday ? AppColors.primaryText : AppColors.mutedText,
                  fontWeight: isToday ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              Text(
                _scheduleDetails(day.dayOfWeek),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        if (isToday)
          const Icon(Icons.arrow_right_alt, color: AppColors.accentLime),
      ],
    ),
  );
}

class _MuscleHeatmapCard extends StatelessWidget {
  const _MuscleHeatmapCard({
    required this.selectedMuscle,
    required this.activeWorkoutMuscles,
    required this.completedMuscles,
    required this.setVolume,
    required this.onSelected,
    required this.isBackView,
    required this.onViewChanged,
  });

  final String selectedMuscle;
  final Set<String> activeWorkoutMuscles;
  final Set<String> completedMuscles;
  final int setVolume;
  final ValueChanged<String> onSelected;
  final bool isBackView;
  final ValueChanged<bool> onViewChanged;

  @override
  Widget build(BuildContext context) {
    return ClayContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kas Haritası',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Ön')),
                  ButtonSegment(value: true, label: Text('Arka')),
                ],
                selected: {isBackView},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    onViewChanged(selection.first),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfacePressed,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.clayBorder),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final diagramSize = Size(constraints.maxWidth, 276);
                final painter = MuscleHeatmapPainter(
                  selectedMuscle: selectedMuscle,
                  isBackView: isBackView,
                  activeWorkoutMuscles: activeWorkoutMuscles,
                  completedMuscles: completedMuscles,
                );
                return GestureDetector(
                  key: const ValueKey('muscle-diagram'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final muscle = painter.muscleAt(
                      details.localPosition,
                      diagramSize,
                    );
                    if (muscle != null) onSelected(muscle);
                  },
                  child: CustomPaint(size: diagramSize, painter: painter),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(color: AppColors.accentRed, label: 'Hedef Kas'),
              _LegendDot(
                color: Color(0x85FF3B4E),
                label: 'Programdaki Kaslar',
              ),
              _LegendDot(color: AppColors.accentLime, label: 'Tamamlandı'),
              _LegendDot(color: AppColors.surfaceElevated, label: 'Pasif'),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Kas Grupları',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (isBackView ? _backMuscles : _frontMuscles).map((muscle) {
              final isSelected = selectedMuscle == muscle;
              final isActiveInPlan = activeWorkoutMuscles.contains(muscle);
              final isDone = completedMuscles.contains(muscle);
              return ChoiceChip(
                label: Text(_muscleDisplayName(muscle)),
                selected: isSelected,
                onSelected: (_) => onSelected(muscle),
                backgroundColor: isDone
                    ? AppColors.accentLime.withValues(alpha: 0.16)
                    : isActiveInPlan
                    ? AppColors.accentRed.withValues(alpha: 0.16)
                    : AppColors.surfacePressed,
                selectedColor: AppColors.accentLime,
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.primaryBackground
                      : isDone
                      ? AppColors.accentLime
                      : AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(
                  color: isDone
                      ? AppColors.accentLime.withValues(alpha: 0.5)
                      : isActiveInPlan
                      ? AppColors.accentRed.withValues(alpha: 0.45)
                      : AppColors.clayBorder,
                ),
                showCheckmark: false,
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Kasa dokunarak odaklan · ${_splitDisplayName(selectedMuscle)} · $setVolume set',
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.clayBorder),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
        ),
      ],
    );
  }
}

String _scheduleDetails(int dayOfWeek) => switch (dayOfWeek) {
  1 => 'Göğüs pres · omuz pres · arka kol',
  2 => 'Lat pulldown · kürek · ön kol',
  4 => 'Squat · kalça · arka bacak · baldır',
  5 => 'Pres · kürek · yan açış · curl',
  _ => 'Dinlenme · hafif mobilite · toparlanma',
};

String _splitDisplayName(String key) => switch (key) {
  'Leg Day' => 'Bacak Günü',
  'Chest Day' => 'Göğüs Günü',
  'Upper Body' => 'Üst Vücut',
  'Pull' => 'Çekiş (Pull)',
  'Push' => 'İtiş (Push)',
  'Legs' => 'Bacak',
  'Recovery' => 'Dinlenme',
  _ => _muscleDisplayName(key),
};

String _muscleDisplayName(String muscle) => switch (muscle) {
  'Chest' => 'Göğüs',
  'Front Delts' => 'Ön Omuz',
  'Biceps' => 'Biceps',
  'Forearms' => 'Ön Kol',
  'Abs' => 'Karın',
  'Obliques' => 'Yan Karın',
  'Quads' => 'Ön Bacak',
  'Traps' => 'Trapez',
  'Rear Delts' => 'Arka Omuz',
  'Lats' => 'Kanat (Sırt)',
  'Lower Back' => 'Bel',
  'Triceps' => 'Triceps',
  'Glutes' => 'Kalça',
  'Hamstrings' => 'Arka Bacak',
  'Calves' => 'Baldır',
  _ => muscle,
};

FlatIconType _iconForMuscle(String muscle) {
  if (muscle.contains('Chest')) return FlatIconType.chest;
  if (muscle.contains('Leg') ||
      muscle.contains('Quad') ||
      muscle.contains('Hamstring') ||
      muscle.contains('Calf') ||
      muscle.contains('Glute')) {
    return FlatIconType.leg;
  }
  if (muscle.contains('Arm') ||
      muscle.contains('Biceps') ||
      muscle.contains('Triceps') ||
      muscle.contains('Delts')) {
    return FlatIconType.arm;
  }
  return FlatIconType.workout;
}
