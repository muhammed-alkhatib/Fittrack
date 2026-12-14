import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import 'nutrition/nutrition_view.dart';
import 'progress/progress_view.dart';
import 'run_tracker/run_tracker_view.dart';
import 'workouts/workouts_view.dart';

/// Root navigation shell hosting the 4 core FitTrack tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const _pages = [
    WorkoutsView(),
    RunTrackerView(),
    NutritionView(),
    ProgressView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.clayBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.fitness_center),
              label: 'Antrenmanlar',
            ),
            NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Koşu'),
            NavigationDestination(
              icon: Icon(Icons.restaurant_outlined),
              label: 'Beslenme',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              label: 'İlerleme',
            ),
          ],
        ),
      ),
    );
  }
}
