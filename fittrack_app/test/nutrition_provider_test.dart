import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fittrack_app/providers/nutrition_provider.dart';
import 'package:fittrack_app/services/local_fitness_store.dart';

void main() {
  test(
    'NutritionProvider stores per-day meals and sticky notes keyed by YYYY-MM-DD',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = await LocalFitnessStore.create();
      final provider = NutritionProvider(store: store);

      await provider.logMeal(
        name: 'Oats & Whey',
        mealType: 'Breakfast',
        calories: 420,
        protein: 34,
        dateKey: '2026-12-10',
      );
      await provider.updateStickyNote(
        'Felt strong after morning meal',
        dateKey: '2026-12-10',
      );

      await provider.logMeal(
        name: 'Chicken Bowl',
        mealType: 'Lunch',
        calories: 580,
        protein: 48,
        dateKey: '2026-12-12',
      );

      expect(provider.historyDays.length, 2);
      expect(provider.historyDays.first.dateKey, '2026-12-12');
      expect(provider.historyDays.last.dateKey, '2026-12-10');
      expect(provider.logForDate('2026-12-10').totalCalories, 420);
      expect(
        provider.logForDate('2026-12-10').note,
        'Felt strong after morning meal',
      );

      // Verify persistence across provider instances
      final restored = NutritionProvider(store: store);
      await restored.loadDailySummary();
      expect(restored.historyDays.length, 2);
      expect(
        restored.logForDate('2026-12-10').note,
        'Felt strong after morning meal',
      );
      expect(restored.logForDate('2026-12-12').totalProtein, 48);
    },
  );
}
