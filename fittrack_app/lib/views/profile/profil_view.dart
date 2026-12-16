import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/body_measurement_model.dart';
import '../../providers/progress_provider.dart';
import '../../services/profile_service.dart';
import '../progress/widgets/account_card.dart';
import '../progress/widgets/body_metrics_card.dart';
import '../progress/widgets/dual_metric_chart.dart';
import '../progress/widgets/profile_identity_card.dart';

class ProfilView extends StatefulWidget {
  const ProfilView({super.key});

  @override
  State<ProfilView> createState() => _ProfilViewState();
}

class _ProfilViewState extends State<ProfilView> {
  final ProfileService _profile = ProfileService();
  late Future<UserProfileData> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _profile.initialize();
  }

  void _retryInitialization() {
    setState(() => _initialization = _profile.initialize());
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ProfileService>.value(
      value: _profile,
      child: FutureBuilder<UserProfileData>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Profil')),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Profil bilgileri yüklenemedi.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _retryInitialization,
                        child: const Text('Yeniden Dene'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return Scaffold(
              appBar: AppBar(title: const Text('Profil')),
              body: const Center(child: CircularProgressIndicator()),
            );
          }

          return Consumer<ProfileService>(
            builder: (context, profile, _) {
              final progress = context.watch<ProgressProvider>();
              return Scaffold(
                appBar: AppBar(title: const Text('Profil')),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ProfileIdentityCard(
                      progress: progress,
                      profileData: profile.profileData,
                      onProfileUpdated: _refresh,
                    ),
                    const SizedBox(height: 12),
                    BodyMetricsCard(
                      profileData: profile.profileData,
                      onProfileUpdated: _refresh,
                    ),
                    const SizedBox(height: 12),
                    DualMetricChart(
                      history: profile.profileData.history,
                      onMeasurementAdded: _refresh,
                    ),
                    const SizedBox(height: 12),
                    AccountCard(
                      profileData: profile.profileData,
                      onProfileUpdated: _refresh,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _refresh() {
    if (mounted) setState(() {});
  }
}
