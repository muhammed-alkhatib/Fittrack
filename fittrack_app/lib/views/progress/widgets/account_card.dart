import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/body_measurement_model.dart';
import '../../../services/profile_service.dart';

class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.profileData,
    required this.onProfileUpdated,
  });

  final UserProfileData profileData;
  final VoidCallback onProfileUpdated;

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = profileData.isLoggedIn;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.clayBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hesap',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryText,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                isLoggedIn ? Icons.check_circle_outline : Icons.error_outline,
                color: isLoggedIn ? AppColors.accentLime : AppColors.accentRed,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLoggedIn ? 'Oturum Açık' : 'Çevrimdışı Mod',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      isLoggedIn ? profileData.email : 'Veriler yerel belleğe kaydediliyor',
                      style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLoggedIn
                      ? AppColors.surfaceElevated
                      : AppColors.accentLime,
                  foregroundColor: isLoggedIn
                      ? AppColors.accentRed
                      : AppColors.primaryBackground,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: Icon(
                  isLoggedIn ? Icons.logout_rounded : Icons.login_rounded,
                  size: 16,
                ),
                label: Text(isLoggedIn ? 'Çıkış Yap' : 'Giriş Yap'),
                onPressed: () async {
                  await ProfileService().toggleLogin(!isLoggedIn);
                  onProfileUpdated();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          !isLoggedIn
                              ? 'Başarıyla giriş yapıldı.'
                              : 'Çıkış yapıldı (Yerel mod etkin).',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
