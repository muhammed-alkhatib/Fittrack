import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../providers/progress_provider.dart';

class AchievementItem {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class AchievementsBottomSheet extends StatelessWidget {
  const AchievementsBottomSheet({super.key, required this.progress});

  final ProgressProvider progress;

  static const List<AchievementItem> _allAchievements = [
    AchievementItem(
      id: 'leg_day_master',
      title: 'Bacak Ustası',
      description: '5 bacak antrenmanı',
      icon: Icons.fitness_center,
      color: Color(0xFFFF9F43),
    ),
    AchievementItem(
      id: 'seven_day_streak',
      title: '7 Gün Seri',
      description: 'Üst üste 7 gün aktiflik',
      icon: Icons.local_fire_department,
      color: AppColors.accentRed,
    ),
    AchievementItem(
      id: '28_day_finisher',
      title: '28 Gün Şampiyonu',
      description: '1 tam antrenman döngüsü',
      icon: Icons.emoji_events,
      color: Color(0xFF8BB9E8),
    ),
    AchievementItem(
      id: 'chest_crusher',
      title: 'Göğüs Canavarı',
      description: '5 göğüs antrenmanı',
      icon: Icons.sports_gymnastics,
      color: Color(0xFFD58A54),
    ),
    AchievementItem(
      id: 'nutrition_tracker',
      title: 'Beslenme Takipçisi',
      description: '7 gün öğün kaydı',
      icon: Icons.restaurant_menu,
      color: AppColors.accentLime,
    ),
  ];

  static void show(BuildContext context, ProgressProvider progress) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AchievementsBottomSheet(progress: progress),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.unlockedMedalIds.toSet();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.mutedText.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.stars_rounded,
                color: AppColors.accentLime,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Başarımlar ve Madalyalar',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(color: AppColors.clayBorder),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _allAchievements.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = _allAchievements[index];
                final isUnlocked = unlocked.contains(item.id);

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? AppColors.surfaceElevated
                        : AppColors.primaryBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.icon,
                        color: isUnlocked ? item.color : AppColors.mutedText,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isUnlocked
                                    ? AppColors.primaryText
                                    : AppColors.mutedText,
                              ),
                            ),
                            Text(
                              item.description,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        isUnlocked ? 'Kazanıldı' : 'Kilitli',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isUnlocked
                              ? AppColors.accentLime
                              : AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
