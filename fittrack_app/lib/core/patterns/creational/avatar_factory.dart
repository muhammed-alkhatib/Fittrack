import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

class PresetAvatar {
  final String id;
  final String name;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const PresetAvatar({
    required this.id,
    required this.name,
    required this.icon,
    required this.backgroundColor,
    this.iconColor = AppColors.primaryText,
  });
}

/// Creational Pattern: Factory Method Pattern for creating and retrieving
/// preset avatar models.
class AvatarFactory {
  AvatarFactory._();

  static const List<PresetAvatar> _presets = [
    PresetAvatar(
      id: 'avatar_warrior',
      name: 'Savaşçı',
      icon: Icons.fitness_center_rounded,
      backgroundColor: Color(0xFF2C3E50),
      iconColor: AppColors.accentLime,
    ),
    PresetAvatar(
      id: 'avatar_runner',
      name: 'Koşucu',
      icon: Icons.directions_run_rounded,
      backgroundColor: Color(0xFF2A5298),
      iconColor: AppColors.accentLime,
    ),
    PresetAvatar(
      id: 'avatar_lightning',
      name: 'Şimşek',
      icon: Icons.flash_on_rounded,
      backgroundColor: Color(0xFFD35400),
      iconColor: Color(0xFFFFD700),
    ),
    PresetAvatar(
      id: 'avatar_fire',
      name: 'Ateş',
      icon: Icons.local_fire_department_rounded,
      backgroundColor: Color(0xFF78281F),
      iconColor: AppColors.accentRed,
    ),
    PresetAvatar(
      id: 'avatar_shield',
      name: 'Muhafız',
      icon: Icons.shield_rounded,
      backgroundColor: Color(0xFF1B4F72),
      iconColor: Color(0xFF5DADE2),
    ),
    PresetAvatar(
      id: 'avatar_zen',
      name: 'Denge',
      icon: Icons.self_improvement_rounded,
      backgroundColor: Color(0xFF1E8449),
      iconColor: Color(0xFFA9DFBF),
    ),
    PresetAvatar(
      id: 'avatar_cyclist',
      name: 'Bisikletçi',
      icon: Icons.directions_bike_rounded,
      backgroundColor: Color(0xFF6C3483),
      iconColor: Color(0xFFD2B4DE),
    ),
    PresetAvatar(
      id: 'avatar_champion',
      name: 'Şampiyon',
      icon: Icons.emoji_events_rounded,
      backgroundColor: Color(0xFFB7950B),
      iconColor: Color(0xFFF9E79F),
    ),
  ];

  /// Returns all available preset avatars.
  static List<PresetAvatar> getAllPresets() => List.unmodifiable(_presets);

  /// Retrieves a specific preset by its unique ID, defaulting to warrior.
  static PresetAvatar getById(String id) {
    return _presets.firstWhere(
      (avatar) => avatar.id == id,
      orElse: () => _presets.first,
    );
  }
}
