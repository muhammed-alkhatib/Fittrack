import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/daily_nutrition_log.dart';
import '../../models/meal_model.dart';
import '../../providers/nutrition_provider.dart';
import '../../providers/progress_provider.dart';
import '../widgets/clay_container.dart';
import '../widgets/flat_vector_icon.dart';

/// Nutrition (`Beslenme`) screen built on Deep Midnight (#090D16) + Tactile 3D
/// Claymorphism surfaces.
///
/// Educational note on layout safety:
/// Every scrollable zone uses bounded-size children without vertical `Spacer`
/// or unbounded `Expanded`/`Flex` widgets, preventing blank-screen layout
/// collapses on both narrow mobile screens and wide desktop/Chrome viewports.
class NutritionView extends StatefulWidget {
  const NutritionView({super.key});

  @override
  State<NutritionView> createState() => _NutritionViewState();
}

class _NutritionViewState extends State<NutritionView> {
  static const _categories = [
    'Tümü',
    'Kahvaltı',
    'Ana Öğün',
    'Salata',
    'Shake',
  ];

  /// Canonical backend meal types mapped to Turkish display titles.
  static const _mealSections = [
    ('Breakfast', 'Kahvaltı'),
    ('Lunch', 'Öğle'),
    ('Dinner/Snacks', 'Akşam / Atıştırmalık'),
  ];

  static const _mealSuggestions = [
    _MealSuggestion(
      name: 'Tavuklu Tam Buğday Dürüm',
      category: 'Ana Öğün',
      icon: FlatIconType.protein,
      ingredients: ['Tavuk göğsü', 'Tam buğday lavaş', 'Ispanak', 'Süzme yoğurt'],
      note: 'Hızlı öğün · Yaklaşık 10 dakikada hazır pratik protein kaynağı.',
      calories: 445,
      protein: 41,
    ),
    _MealSuggestion(
      name: 'Yüksek Proteinli Kahvaltı Kasesi',
      category: 'Kahvaltı',
      icon: FlatIconType.protein,
      ingredients: ['Süzme yoğurt', 'Yulaf', 'Yaban mersini', 'Chia tohumu'],
      note: 'Yulafı yoğurtla karıştırıp meyve ve chia ile servis edin.',
      calories: 420,
      protein: 32,
    ),
    _MealSuggestion(
      name: 'Ispanaklı Yumurta Tost',
      category: 'Kahvaltı',
      icon: FlatIconType.protein,
      ingredients: ['Yumurta', 'Tam tahıllı ekmek', 'Ispanak', 'Avokado'],
      note: 'Kızarmış ekmek üzerine sotelenmiş ıspanak, yumurta ve avokado.',
      calories: 390,
      protein: 25,
    ),
    _MealSuggestion(
      name: 'Tavuk & Esmer Pirinç Kasesi',
      category: 'Ana Öğün',
      icon: FlatIconType.protein,
      ingredients: ['Tavuk göğsü', 'Esmer pirinç', 'Brokoli', 'Zeytinyağı'],
      note: 'Izgara tavuk ve buharda brokoliyi sıcak pirinç üzerinde sunun.',
      calories: 560,
      protein: 46,
    ),
    _MealSuggestion(
      name: 'Biftek & Tatlı Patates',
      category: 'Ana Öğün',
      icon: FlatIconType.protein,
      ingredients: ['Biftek', 'Tatlı patates', 'Taze fasulye'],
      note: 'Mühürlenmiş biftek yanında fırınlanmış tatlı patates ve fasulye.',
      calories: 620,
      protein: 48,
    ),
    _MealSuggestion(
      name: 'Tavuklu Akdeniz Salatası',
      category: 'Salata',
      icon: FlatIconType.salad,
      ingredients: ['Tavuk göğsü', 'Marul', 'Salatalık', 'Domates', 'Beyaz peynir'],
      note: 'Taze yeşillikleri ızgara tavuk ve peynirle harmanlayın.',
      calories: 420,
      protein: 40,
    ),
    _MealSuggestion(
      name: 'Nohutlu Avokado Salatası',
      category: 'Salata',
      icon: FlatIconType.salad,
      ingredients: ['Nohut', 'Avokado', 'Salatalık', 'Ispanak', 'Limon'],
      note: 'Malzemeleri karıştırıp taze limon suyu ile tatlandırın.',
      calories: 390,
      protein: 18,
    ),
    _MealSuggestion(
      name: 'Muzlu Fıstık Ezmeli Shake',
      category: 'Shake',
      icon: FlatIconType.drink,
      ingredients: ['Süt', 'Muz', 'Fıstık ezmesi', 'Whey protein'],
      note: 'Antrenman sonrası hızlı toparlanma için pürüzsüz olana dek karıştırın.',
      calories: 450,
      protein: 38,
    ),
    _MealSuggestion(
      name: 'Orman Meyveli Toparlanma Shake',
      category: 'Shake',
      icon: FlatIconType.drink,
      ingredients: ['Süzme yoğurt', 'Süt', 'Çilek', 'Whey protein'],
      note: 'Yoğurt, süt, çilek ve proteini blenderdan geçirin.',
      calories: 360,
      protein: 35,
    ),
  ];

  String _selectedCategory = 'Tümü';
  final Set<String> _includedIngredients = {};
  final Set<String> _excludedIngredients = {};
  bool _isNoteExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = context.read<NutritionProvider>();
        if (provider.historyDays.isEmpty && !provider.isLoading) {
          provider.loadDailySummary();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<NutritionProvider, ProgressProvider>(
      builder: (context, provider, settings, _) {
        final activeLog = provider.activeDayLog;
        final calories = activeLog.totalCalories;
        final protein = activeLog.totalProtein;

        final included = _includedIngredients.map(_normalizeIngredient).toSet();
        final excluded = _excludedIngredients.map(_normalizeIngredient).toSet();
        final suggestions = _mealSuggestions.where((meal) {
          final ingredients = meal.ingredients
              .map(_normalizeIngredient)
              .toSet();
          return (_selectedCategory == 'Tümü' ||
                  meal.category == _selectedCategory) &&
              included.every(ingredients.contains) &&
              !excluded.any(ingredients.contains);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Beslenme'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showMealDialog(context, provider),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Öğün Ekle'),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 860;
              return RefreshIndicator(
                onRefresh: provider.loadDailySummary,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 28 : 16,
                        vertical: 16,
                      ),
                      children: [
                        _ActiveDayToolbar(
                          dateKey: provider.selectedDateKey,
                          isToday: provider.isViewingToday,
                          streak: provider.streak,
                          onPreviousDay: () {
                            final current =
                                DateTime.tryParse(provider.selectedDateKey) ??
                                DateTime.now();
                            provider.selectDate(
                              NutritionProvider.formatDateKey(
                                current.subtract(const Duration(days: 1)),
                              ),
                            );
                          },
                          onNextDay: provider.isViewingToday
                              ? null
                              : () {
                                  final current =
                                      DateTime.tryParse(
                                        provider.selectedDateKey,
                                      ) ??
                                      DateTime.now();
                                  provider.selectDate(
                                    NutritionProvider.formatDateKey(
                                      current.add(const Duration(days: 1)),
                                    ),
                                  );
                                },
                          onJumpToday: () =>
                              provider.selectDate(provider.todayKey),
                        ),
                        const SizedBox(height: 14),
                        _CompactMacroSummary(
                          calories: calories,
                          calorieGoal: settings.dailyCalorieTarget,
                          protein: protein,
                          proteinGoal: settings.dailyProteinTarget,
                        ),
                        const SizedBox(height: 14),
                        _DailyStickyNoteCard(
                          dateKey: provider.selectedDateKey,
                          log: activeLog,
                          mealSections: _mealSections,
                          isExpanded: _isNoteExpanded,
                          onToggleExpanded: () => setState(
                            () => _isNoteExpanded = !_isNoteExpanded,
                          ),
                          onSaveNote: (text) async {
                            await provider.updateStickyNote(text);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${provider.selectedDateKey} notu kaydedildi.',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                        if (provider.error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            provider.error!,
                            style: const TextStyle(color: AppColors.accentRed),
                          ),
                        ],
                        if (provider.isLoading)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        const SizedBox(height: 20),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildMealsSection(context, provider),
                                    const SizedBox(height: 24),
                                    _buildHistorySection(context, provider),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: _buildSuggestionsSection(
                                  context,
                                  provider,
                                  suggestions,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _buildMealsSection(context, provider),
                          const SizedBox(height: 22),
                          _buildHistorySection(context, provider),
                          const SizedBox(height: 22),
                          _buildSuggestionsSection(
                            context,
                            provider,
                            suggestions,
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMealsSection(BuildContext context, NutritionProvider provider) {
    final activeMeals = provider.meals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClaySectionHeader(
          title: provider.isViewingToday
              ? 'Bugünün Öğünleri'
              : '${provider.selectedDateKey} Öğünleri',
          subtitle: '${activeMeals.length} öğün kaydedildi',
          trailing: TextButton.icon(
            onPressed: provider.isSaving
                ? null
                : () => _showMealDialog(context, provider),
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text('Ekle'),
          ),
        ),
        const SizedBox(height: 10),
        if (activeMeals.isEmpty)
          ClayContainer(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(
                  Icons.restaurant_menu_outlined,
                  color: AppColors.mutedText,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Bu gün için henüz öğün eklenmedi. Hızlı ekle veya önerilerden seç.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ),
              ],
            ),
          )
        else
          for (final section in _mealSections) ...[
            Builder(
              builder: (context) {
                final items = activeMeals
                    .where((meal) => meal.mealType == section.$1)
                    .toList();
                if (items.isEmpty) return const SizedBox.shrink();
                final sectionKcal = items.fold<int>(
                  0,
                  (sum, m) => sum + m.calories,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              section.$2,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '$sectionKcal kcal',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final meal in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _mealTile(meal, provider),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
      ],
    );
  }

  Widget _buildHistorySection(
    BuildContext context,
    NutritionProvider provider,
  ) {
    final days = provider.historyDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClaySectionHeader(
          title: 'Günlük Geçmiş',
          subtitle: 'Detayları görmek için bir güne dokun (YYYY-AA-GG)',
        ),
        const SizedBox(height: 10),
        if (days.isEmpty)
          const ClayContainer(
            padding: EdgeInsets.all(16),
            child: Text(
              'Henüz kayıtlı gün yok. İlk öğününü veya notunu eklediğinde burada listelenir.',
              style: TextStyle(color: AppColors.mutedText),
            ),
          )
        else
          for (final log in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClayContainer(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                borderColor: log.dateKey == provider.selectedDateKey
                    ? AppColors.accentLime.withValues(alpha: 0.65)
                    : AppColors.clayBorder,
                onTap: () => _showDayDetailsSheet(context, provider, log),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: log.dateKey == provider.todayKey
                            ? AppColors.accentLime.withValues(alpha: 0.16)
                            : AppColors.surfacePressed,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: log.dateKey == provider.todayKey
                              ? AppColors.accentLime.withValues(alpha: 0.45)
                              : AppColors.clayBorder,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            log.dateKey == provider.todayKey
                                ? 'Bugün'
                                : log.dateKey.substring(5),
                            style: TextStyle(
                              color: log.dateKey == provider.todayKey
                                  ? AppColors.accentLime
                                  : AppColors.primaryText,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            log.dateKey.substring(0, 4),
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${log.totalCalories} kcal',
                                style: const TextStyle(
                                  color: AppColors.accentRed,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${log.totalProtein.toStringAsFixed(0)} g protein',
                                style: const TextStyle(
                                  color: AppColors.accentLime,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '· ${log.meals.length} öğün',
                                style: const TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          if (log.note.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Not: ${log.note.trim()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.mutedText,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildSuggestionsSection(
    BuildContext context,
    NutritionProvider provider,
    List<_MealSuggestion> suggestions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ClaySectionHeader(
          title: 'Öğün Önerileri',
          subtitle: 'Malzemeye veya kategoriye göre filtrele',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final selected = _selectedCategory == category;
              return ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) => setState(() => _selectedCategory = category),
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
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _editIngredientFilter(include: true),
                icon: const Icon(Icons.add, size: 17),
                label: Text('İçersin · ${_includedIngredients.length}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _editIngredientFilter(include: false),
                icon: const Icon(Icons.remove, size: 17),
                label: Text('Hariç · ${_excludedIngredients.length}'),
              ),
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Filtreleri temizle',
                onPressed: _clearFilters,
                icon: const Icon(Icons.filter_alt_off),
              ),
            ],
          ],
        ),
        if (_includedIngredients.isNotEmpty ||
            _excludedIngredients.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final ingredient in _includedIngredients)
                _activeIngredientChip(ingredient, include: true),
              for (final ingredient in _excludedIngredients)
                _activeIngredientChip(ingredient, include: false),
            ],
          ),
        ],
        const SizedBox(height: 10),
        if (suggestions.isEmpty)
          const ClayContainer(
            padding: EdgeInsets.all(18),
            child: Center(
              child: Text(
                'Bu filtrelere uyan öğün bulunamadı.',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
          )
        else
          for (final meal in suggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _suggestionCard(meal, provider),
            ),
      ],
    );
  }

  bool get _hasActiveFilters =>
      _selectedCategory != 'Tümü' ||
      _includedIngredients.isNotEmpty ||
      _excludedIngredients.isNotEmpty;

  static String _normalizeIngredient(String ingredient) =>
      ingredient.trim().toLowerCase();

  List<String> get _availableIngredients =>
      _mealSuggestions.expand((meal) => meal.ingredients).toSet().toList()
        ..sort();

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'Tümü';
      _includedIngredients.clear();
      _excludedIngredients.clear();
    });
  }

  Future<void> _editIngredientFilter({required bool include}) async {
    final selected = Set<String>.from(
      include ? _includedIngredients : _excludedIngredients,
    );
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    include ? 'İçerilecek malzemeler' : 'Hariç tutulacaklar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final ingredient in _availableIngredients)
                            FilterChip(
                              label: Text(ingredient),
                              selected: selected.contains(ingredient),
                              selectedColor: include
                                  ? AppColors.accentLime
                                  : AppColors.accentRed,
                              labelStyle: TextStyle(
                                color: selected.contains(ingredient)
                                    ? AppColors.primaryBackground
                                    : AppColors.primaryText,
                              ),
                              onSelected: (value) => setSheetState(() {
                                if (value) {
                                  selected.add(ingredient);
                                } else {
                                  selected.remove(ingredient);
                                }
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => setSheetState(selected.clear),
                        child: const Text('Temizle'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, selected),
                        child: const Text('Uygula'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (include) {
        _includedIngredients
          ..clear()
          ..addAll(result);
        _excludedIngredients.removeAll(result);
      } else {
        _excludedIngredients
          ..clear()
          ..addAll(result);
        _includedIngredients.removeAll(result);
      }
    });
  }

  Widget _activeIngredientChip(String ingredient, {required bool include}) =>
      InputChip(
        label: Text('${include ? '+' : '−'} $ingredient'),
        labelStyle: TextStyle(
          color: include ? AppColors.accentLime : AppColors.accentRed,
          fontSize: 12,
        ),
        deleteIconColor: include ? AppColors.accentLime : AppColors.accentRed,
        onDeleted: () => setState(
          () => (include ? _includedIngredients : _excludedIngredients).remove(
            ingredient,
          ),
        ),
        backgroundColor: AppColors.surface,
        visualDensity: VisualDensity.compact,
      );

  Widget _suggestionCard(_MealSuggestion meal, NutritionProvider provider) =>
      ClayContainer(
        padding: const EdgeInsets.all(14),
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
                  child: FlatVectorIcon(type: meal.icon, size: 34),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meal.category,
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
            const SizedBox(height: 10),
            Text(
              meal.note,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text(
              'Malzemeler · ${meal.ingredients.join(', ')}',
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${meal.calories} kcal',
                        style: const TextStyle(
                          color: AppColors.accentRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${meal.protein} g protein',
                        style: const TextStyle(
                          color: AppColors.accentLime,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: provider.isSaving
                      ? null
                      : () => provider.logMeal(
                          name: meal.name,
                          mealType: _mealTypeFor(meal.category),
                          calories: meal.calories,
                          protein: meal.protein.toDouble(),
                        ),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Ekle'),
                ),
              ],
            ),
          ],
        ),
      );

  String _mealTypeFor(String category) => switch (category) {
    'Kahvaltı' => 'Breakfast',
    'Shake' => 'Dinner/Snacks',
    _ => 'Lunch',
  };

  Widget _mealTile(MealModel meal, NutritionProvider provider) => ClayContainer(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    borderRadius: 16,
    color: AppColors.surfaceElevated,
    child: Row(
      children: [
        FlatVectorIcon(type: _iconForMealName(meal.name), size: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meal.name,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${meal.calories} kcal · ${meal.protein.toStringAsFixed(0)} g protein',
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          TimeOfDay.fromDateTime(meal.loggedAt).format(context),
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
        ),
        IconButton(
          tooltip: 'Öğünü sil',
          visualDensity: VisualDensity.compact,
          onPressed: () => provider.removeMeal(meal),
          icon: const Icon(
            Icons.delete_outline,
            color: AppColors.mutedText,
            size: 18,
          ),
        ),
      ],
    ),
  );

  Future<void> _showDayDetailsSheet(
    BuildContext context,
    NutritionProvider provider,
    DailyNutritionLog log,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.dateKey == provider.todayKey
                            ? 'Bugün · ${log.dateKey}'
                            : log.dateKey,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${log.totalCalories} kcal · ${log.totalProtein.toStringAsFixed(0)} g protein',
                        style: const TextStyle(color: AppColors.mutedText),
                      ),
                    ],
                  ),
                  FilledButton(
                    onPressed: () {
                      provider.selectDate(log.dateKey);
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Bu Günü Aç'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClayContainer(
                color: AppColors.surfaceElevated,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          color: AppColors.accentLime,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Günlük Not (Not)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      log.note.trim().isEmpty
                          ? 'Bu gün için kayıtlı not bulunmuyor.'
                          : log.note.trim(),
                      style: TextStyle(
                        color: log.note.trim().isEmpty
                            ? AppColors.mutedText
                            : AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Öğün Detayları (${log.meals.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (log.meals.isEmpty)
                const Text(
                  'Bu güne ait öğün kaydı yok.',
                  style: TextStyle(color: AppColors.mutedText),
                )
              else
                for (final meal in log.meals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ClayContainer(
                      color: AppColors.surfacePressed,
                      borderRadius: 14,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          FlatVectorIcon(
                            type: _iconForMealName(meal.name),
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  meal.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${_displayMealType(meal.mealType)} · ${meal.calories} kcal · ${meal.protein.toStringAsFixed(0)} g',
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
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  String _displayMealType(String canonicalType) => switch (canonicalType) {
    'Breakfast' => 'Kahvaltı',
    'Lunch' => 'Öğle',
    _ => 'Akşam / Atıştırmalık',
  };

  Future<void> _showMealDialog(
    BuildContext context,
    NutritionProvider provider,
  ) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final calories = TextEditingController();
    final protein = TextEditingController();
    var mealType = 'Breakfast';
    final values = await showDialog<(String, String, int, double)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Öğün Ekle (${provider.selectedDateKey})'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Öğün adı'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Öğün adını girin'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: mealType,
                    decoration: const InputDecoration(labelText: 'Öğün zamanı'),
                    items: _mealSections
                        .map(
                          (type) => DropdownMenuItem(
                            value: type.$1,
                            child: Text(type.$2),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => mealType = value ?? mealType),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: calories,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kalori (kcal)',
                    ),
                    validator: _numberValidator,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: protein,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Protein (g)',
                    ),
                    validator: _numberValidator,
                  ),
                ],
              ),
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
                    name.text.trim(),
                    mealType,
                    int.parse(calories.text),
                    double.parse(protein.text),
                  ));
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    calories.dispose();
    protein.dispose();
    if (values != null && mounted) {
      await provider.logMeal(
        name: values.$1,
        mealType: values.$2,
        calories: values.$3,
        protein: values.$4,
      );
    }
  }

  String? _numberValidator(String? value) =>
      value == null || double.tryParse(value) == null || double.parse(value) < 0
      ? 'Geçerli bir sayı girin'
      : null;
}

class _ActiveDayToolbar extends StatelessWidget {
  const _ActiveDayToolbar({
    required this.dateKey,
    required this.isToday,
    required this.streak,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onJumpToday,
  });

  final String dateKey;
  final bool isToday;
  final int streak;
  final VoidCallback onPreviousDay;
  final VoidCallback? onNextDay;
  final VoidCallback onJumpToday;

  @override
  Widget build(BuildContext context) {
    return ClayContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: 18,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Önceki gün',
                visualDensity: VisualDensity.compact,
                onPressed: onPreviousDay,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                isToday ? 'Bugün · $dateKey' : dateKey,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: 'Sonraki gün',
                visualDensity: VisualDensity.compact,
                onPressed: onNextDay,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isToday) ...[
                TextButton(
                  onPressed: onJumpToday,
                  child: const Text('Bugüne Dön'),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfacePressed,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.clayBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: AppColors.accentRed,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$streak gün seri',
                      style: const TextStyle(
                        color: AppColors.accentLime,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactMacroSummary extends StatelessWidget {
  const _CompactMacroSummary({
    required this.calories,
    required this.calorieGoal,
    required this.protein,
    required this.proteinGoal,
  });

  final int calories;
  final int calorieGoal;
  final double protein;
  final double proteinGoal;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stackVertically = constraints.maxWidth < 340;
        final cards = [
          _MacroCard(
            label: 'Kalori',
            value: calories,
            goal: calorieGoal,
            unit: 'kcal',
            color: AppColors.accentRed,
          ),
          _MacroCard(
            label: 'Protein',
            value: protein,
            goal: proteinGoal,
            unit: 'g',
            color: AppColors.accentLime,
          ),
        ];

        if (stackVertically) {
          return Column(
            children: [cards[0], const SizedBox(height: 10), cards[1]],
          );
        }

        return Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }
}

class _MacroCard extends StatelessWidget {
  const _MacroCard({
    required this.label,
    required this.value,
    required this.goal,
    required this.unit,
    required this.color,
  });

  final String label;
  final num value;
  final num goal;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = goal <= 0 ? 0.0 : (value / goal).clamp(0.0, 1.0);
    return ClayContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      accentGlow: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${value.toStringAsFixed(0)} $unit',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              color: color,
              backgroundColor: AppColors.surfacePressed,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Hedef: ${goal.toStringAsFixed(goal % 1 == 0 ? 0 : 1)} $unit',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Expandable/collapsible Daily Sticky Note (`Not`) card for the active day.
class _DailyStickyNoteCard extends StatefulWidget {
  const _DailyStickyNoteCard({
    required this.dateKey,
    required this.log,
    required this.mealSections,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onSaveNote,
  });

  final String dateKey;
  final DailyNutritionLog log;
  final List<(String, String)> mealSections;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final Future<void> Function(String text) onSaveNote;

  @override
  State<_DailyStickyNoteCard> createState() => _DailyStickyNoteCardState();
}

class _DailyStickyNoteCardState extends State<_DailyStickyNoteCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.log.note);
  }

  @override
  void didUpdateWidget(covariant _DailyStickyNoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dateKey != widget.dateKey ||
        oldWidget.log.note != widget.log.note &&
            _controller.text != widget.log.note) {
      _controller.text = widget.log.note;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.log.note.trim();
    return ClayContainer(
      padding: const EdgeInsets.all(14),
      color: AppColors.surfaceElevated,
      borderColor: widget.isExpanded
          ? AppColors.accentLime.withValues(alpha: 0.5)
          : AppColors.clayBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: widget.onToggleExpanded,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.accentLime.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.sticky_note_2_outlined,
                      color: AppColors.accentLime,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Günlük Not',
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfacePressed,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Not',
                                style: TextStyle(
                                  color: AppColors.accentLime,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preview.isEmpty
                              ? '${widget.log.meals.length} öğün · Not eklemek için dokun'
                              : preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    widget.isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.mutedText,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final section in widget.mealSections)
                        _BreakdownPill(
                          label: section.$2,
                          calories: widget.log.meals
                              .where((m) => m.mealType == section.$1)
                              .fold<int>(0, (s, m) => s + m.calories),
                          protein: widget.log.meals
                              .where((m) => m.mealType == section.$1)
                              .fold<double>(0, (s, m) => s + m.protein),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controller,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: '${widget.dateKey} için Günlük Not (Not)',
                      hintText:
                          'Su tüketimi, enerji durumu, öğün planı veya hatırlatma yaz...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilledButton.icon(
                        onPressed: () => widget.onSaveNote(_controller.text),
                        icon: const Icon(Icons.save_outlined, size: 17),
                        label: const Text('Notu Kaydet'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            crossFadeState: widget.isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }
}

class _BreakdownPill extends StatelessWidget {
  const _BreakdownPill({
    required this.label,
    required this.calories,
    required this.protein,
  });

  final String label;
  final int calories;
  final double protein;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfacePressed,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.clayBorder),
      ),
      child: Text(
        '$label: $calories kcal · ${protein.toStringAsFixed(0)}g',
        style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
      ),
    );
  }
}

class _MealSuggestion {
  const _MealSuggestion({
    required this.name,
    required this.category,
    required this.icon,
    required this.ingredients,
    required this.note,
    required this.calories,
    required this.protein,
  });

  final String name;
  final String category;
  final FlatIconType icon;
  final List<String> ingredients;
  final String note;
  final int calories;
  final int protein;
}

FlatIconType _iconForMealName(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('salad') ||
      normalized.contains('salata') ||
      normalized.contains('greens')) {
    return FlatIconType.salad;
  }
  if (normalized.contains('shake') ||
      normalized.contains('smoothie') ||
      normalized.contains('water')) {
    return FlatIconType.drink;
  }
  return FlatIconType.protein;
}
