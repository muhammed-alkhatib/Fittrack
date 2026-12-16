import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/patterns/creational/avatar_factory.dart';
import '../../../models/body_measurement_model.dart';
import '../../../providers/progress_provider.dart';
import '../../../services/profile_service.dart';
import 'achievements_bottom_sheet.dart';

class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    super.key,
    required this.progress,
    required this.profileData,
    required this.onProfileUpdated,
  });

  final ProgressProvider progress;
  final UserProfileData profileData;
  final VoidCallback onProfileUpdated;

  void _openAvatarPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Profil Resmi Seçin',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Divider(color: AppColors.clayBorder),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: AvatarFactory.getAllPresets().map((preset) {
                final isSelected = profileData.avatarId == preset.id;
                return GestureDetector(
                  onTap: () async {
                    await ProfileService().updateIdentity(
                      avatarId: preset.id,
                      clearCustomAvatar: true,
                    );
                    if (!ctx.mounted) return;
                    onProfileUpdated();
                    Navigator.of(ctx).pop();
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: preset.backgroundColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.accentLime
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(preset.icon, color: preset.iconColor, size: 22),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preset = AvatarFactory.getById(profileData.avatarId);
    final level = progress.level;
    final rank = progress.rank.label;
    final xp = progress.totalXp;
    final xpProgress = progress.state.levelProgress;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.clayBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _openAvatarPicker(context),
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: preset.backgroundColor,
                      child: Icon(
                        preset.icon,
                        color: preset.iconColor,
                        size: 28,
                      ),
                    ),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 9,
                        backgroundColor: AppColors.accentLime,
                        child: Icon(
                          Icons.camera_alt,
                          size: 10,
                          color: AppColors.primaryBackground,
                        ),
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
                    Text(
                      profileData.username,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seviye $level · $rank',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentLime,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    AchievementsBottomSheet.show(context, progress),
                icon: const Icon(Icons.emoji_events_outlined, size: 18),
                label: const Text('Başarımlar'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'XP İlerlemesi',
                style: TextStyle(fontSize: 11, color: AppColors.mutedText),
              ),
              Text(
                '${xp % 500} / 500 XP',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentLime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: xpProgress == 0 ? 0.05 : xpProgress,
              minHeight: 6,
              backgroundColor: AppColors.primaryBackground,
              color: AppColors.accentLime,
            ),
          ),
        ],
      ),
    );
  }
}
