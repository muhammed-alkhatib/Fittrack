import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fittrack_app/core/patterns/creational/api_client_singleton.dart';
import 'package:fittrack_app/models/fitness_progress_model.dart';
import 'package:fittrack_app/providers/progress_provider.dart';
import 'package:fittrack_app/services/local_fitness_store.dart';

void main() {
  test(
    'weight preference converts display values without changing stored kg',
    () {
      final provider = ProgressProvider();

      provider.setWeight(70);
      provider.setWeightUnit('lbs');

      expect(provider.weightKg, 70);
      expect(provider.displayedWeight, closeTo(154.32, 0.01));

      provider.setWeight(160);
      provider.setWeightUnit('kg');

      expect(provider.displayedWeight, closeTo(72.57, 0.01));
    },
  );

  test('distance and nutrition targets update through provider state', () {
    final provider = ProgressProvider();

    provider.setDistanceUnit('mi');
    provider.setDailyCalorieTarget(2400);
    provider.setDailyProteinTarget(165.5);

    expect(provider.displayedRunDistanceFactor, closeTo(1 / 1609.344, 1e-10));
    expect(provider.dailyCalorieTarget, 2400);
    expect(provider.dailyProteinTarget, 165.5);
  });

  test('API endpoint accepts HTTP(S) roots and rejects invalid schemes', () {
    final client = ApiClient();
    final originalEndpoint = client.baseUrl;
    addTearDown(() => client.updateBaseUrl(originalEndpoint));

    client.updateBaseUrl('https://fittrack.example.test/');
    expect(client.baseUrl, 'https://fittrack.example.test');

    expect(
      () => client.updateBaseUrl('ftp://fittrack.example.test'),
      throwsFormatException,
    );
    expect(client.baseUrl, 'https://fittrack.example.test');
  });

  test('workout XP, streaks, medals, and rank cycle progress are awarded', () {
    final provider = ProgressProvider();

    for (var day = 0; day < 7; day++) {
      provider.recordWorkoutCompleted(
        'Chest',
        completedAt: DateTime(2026, 1, day + 1),
      );
    }

    expect(provider.totalXp, 700);
    expect(provider.state.currentStreak, 7);
    expect(provider.unlockedMedalIds, contains('seven_day_streak'));
    expect(provider.unlockedMedalIds, contains('chest_crusher'));

    final cycleProvider = ProgressProvider();
    for (var day = 0; day < 28; day++) {
      cycleProvider.recordWorkoutCompleted(
        'Leg Day',
        completedAt: DateTime(2026, 1, day + 1),
      );
    }

    expect(cycleProvider.completedWorkouts, 28);
    expect(cycleProvider.completedCycles, 1);
    expect(cycleProvider.currentProgramDay, 1);
    expect(cycleProvider.rank, FitnessRank.gold);
    expect(cycleProvider.unlockedMedalIds, contains('28_day_finisher'));
    expect(cycleProvider.unlockedMedalIds, contains('leg_day_master'));
  });

  test('profile preferences and progress survive local store reload', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalFitnessStore.create();
    final provider = ProgressProvider(store: store);
    await provider.load();

    provider.setFitnessGoal('Bulking');
    provider.setWeight(82.5);
    provider.setDistanceUnit('mi');
    provider.recordWorkoutCompleted(
      'Leg Day',
      completedAt: DateTime(2026, 3, 10),
    );
    await provider.flush();

    final restored = ProgressProvider(store: store);
    await restored.load();

    expect(restored.fitnessGoal, 'Bulking');
    expect(restored.weightKg, 82.5);
    expect(restored.distanceUnit, 'mi');
    expect(restored.totalXp, 100);
    expect(restored.completedWorkouts, 1);
  });

  test('recovery days advance the approved seven-day schedule', () {
    final provider = ProgressProvider();
    provider.recordWorkoutCompleted('Push', completedAt: DateTime(2026, 3, 1));
    provider.recordWorkoutCompleted('Pull', completedAt: DateTime(2026, 3, 2));

    expect(provider.currentProgramDay, 3);
    expect(
      provider.completeRecoveryDay(completedAt: DateTime(2026, 3, 3)),
      isTrue,
    );
    expect(provider.currentProgramDay, 4);
    expect(
      provider.completeRecoveryDay(completedAt: DateTime(2026, 3, 3)),
      isFalse,
    );
  });

  test('multiple workouts in one day do not skip program days', () {
    final provider = ProgressProvider();
    final firstDay = DateTime(2026, 4, 1);
    provider.recordWorkoutCompleted('Push', completedAt: firstDay);
    provider.recordWorkoutCompleted('Chest', completedAt: firstDay);

    expect(provider.totalXp, 200);
    expect(provider.currentProgramDay, 2);

    provider.recordWorkoutCompleted('Pull', completedAt: DateTime(2026, 4, 2));
    expect(provider.currentProgramDay, 3);
  });
}
