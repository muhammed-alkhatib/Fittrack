class WorkoutProgramDay {
  const WorkoutProgramDay({
    required this.dayOfWeek,
    required this.title,
    required this.split,
    this.isRestDay = false,
  });

  final int dayOfWeek;
  final String title;
  final String split;
  final bool isRestDay;
}

class WorkoutProgramModel {
  const WorkoutProgramModel._();

  static const cycleLength = 28;
  static const weeklySchedule = [
    WorkoutProgramDay(dayOfWeek: 1, title: 'Push', split: 'Push'),
    WorkoutProgramDay(dayOfWeek: 2, title: 'Pull', split: 'Pull'),
    WorkoutProgramDay(
      dayOfWeek: 3,
      title: 'Recovery',
      split: 'Rest',
      isRestDay: true,
    ),
    WorkoutProgramDay(dayOfWeek: 4, title: 'Legs', split: 'Legs'),
    WorkoutProgramDay(dayOfWeek: 5, title: 'Upper Body', split: 'Upper Body'),
    WorkoutProgramDay(
      dayOfWeek: 6,
      title: 'Recovery',
      split: 'Rest',
      isRestDay: true,
    ),
    WorkoutProgramDay(
      dayOfWeek: 7,
      title: 'Recovery',
      split: 'Rest',
      isRestDay: true,
    ),
  ];

  static const quickStartSplits = [
    'Leg Day',
    'Chest Day',
    'Upper Body',
    'Pull',
    'Push',
  ];

  static WorkoutProgramDay dayAt(int programDay) {
    if (programDay < 1 || programDay > cycleLength) {
      throw RangeError.range(programDay, 1, cycleLength, 'programDay');
    }
    return weeklySchedule[(programDay - 1) % weeklySchedule.length];
  }
}
