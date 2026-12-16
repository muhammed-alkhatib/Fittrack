import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/body_measurement_model.dart';
import '../../../services/profile_service.dart';

class BodyMetricsCard extends StatelessWidget {
  const BodyMetricsCard({
    super.key,
    required this.profileData,
    required this.onProfileUpdated,
  });

  final UserProfileData profileData;
  final VoidCallback onProfileUpdated;

  void _showEditDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final hCtrl = TextEditingController(
      text: profileData.heightCm.toStringAsFixed(0),
    );
    final wCtrl = TextEditingController(
      text: profileData.currentWeightKg.toStringAsFixed(1),
    );
    final tCtrl = TextEditingController(
      text: profileData.targetWeightKg.toStringAsFixed(1),
    );
    final aCtrl = TextEditingController(text: profileData.age.toString());

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Ölçüleri Güncelle', style: TextStyle(fontSize: 16)),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: hCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Boy (cm)'),
                  validator: _validatePositiveNumber,
                ),
                TextFormField(
                  controller: wCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Güncel Kilo (kg)',
                  ),
                  validator: _validatePositiveNumber,
                ),
                TextFormField(
                  controller: tCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Hedef Kilo (kg)',
                  ),
                  validator: _validatePositiveNumber,
                ),
                TextFormField(
                  controller: aCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Yaş'),
                  validator: (value) {
                    final age = int.tryParse((value ?? '').trim());
                    return age == null || age <= 0
                        ? 'Lütfen geçerli bir yaş girin.'
                        : null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final h = _parseNumber(hCtrl.text);
              final w = _parseNumber(wCtrl.text);
              final t = _parseNumber(tCtrl.text);
              final a = int.parse(aCtrl.text);
              try {
                await ProfileService().saveProfile(
                  profileData.copyWith(
                    heightCm: h,
                    currentWeightKg: w,
                    targetWeightKg: t,
                    age: a,
                  ),
                );
                if (w != profileData.currentWeightKg) {
                  await ProfileService().addMeasurement(
                    weightKg: w,
                    date: DateTime.now(),
                  );
                }
                onProfileUpdated();
                if (ctx.mounted) Navigator.of(ctx).pop();
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Ölçümler kaydedilemedi: $error')),
                );
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ).whenComplete(() {
      hCtrl.dispose();
      wCtrl.dispose();
      tCtrl.dispose();
      aCtrl.dispose();
    });
  }

  static double _parseNumber(String value) =>
      double.parse(value.trim().replaceAll(',', '.'));

  static String? _validatePositiveNumber(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Lütfen sıfırdan büyük bir değer girin.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final service = ProfileService();
    final bf = service.computeBodyFat();
    final cat = service.bodyFatStrategy.getCategory(bf, profileData.gender);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.clayBorder),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Vücut Ölçüleri & Yağ Oranı',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.accentLime,
                ),
                onPressed: () => _showEditDialog(context),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.3,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            children: [
              _tile(
                'Boy',
                '${profileData.heightCm.toStringAsFixed(0)} cm',
                Icons.height,
              ),
              _tile(
                'Güncel Kilo',
                '${profileData.currentWeightKg.toStringAsFixed(1)} kg',
                Icons.monitor_weight_outlined,
              ),
              _tile(
                'Hedef Kilo',
                '${profileData.targetWeightKg.toStringAsFixed(1)} kg',
                Icons.flag_outlined,
              ),
              _tile(
                'Cinsiyet / Yaş',
                '${profileData.gender.label}, ${profileData.age}',
                Icons.person_outline,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.pie_chart_outline,
                  color: AppColors.accentLime,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hesaplanan Yağ Oranı',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.mutedText,
                        ),
                      ),
                      Text(
                        '%$bf ($cat)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: AppColors.primaryBackground,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.accentLime),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 9, color: AppColors.mutedText),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
