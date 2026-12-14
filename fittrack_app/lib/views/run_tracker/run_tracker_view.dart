import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/patterns/structural/run_decorator.dart';
import '../../models/run_route_model.dart';
import '../../providers/progress_provider.dart';
import '../../providers/run_provider.dart';
import '../widgets/clay_container.dart';

/// Koşu ve Rota Takibi ekranı (`RunTrackerView`).
///
/// Özellikler:
/// - Üstte karanlık harita üzerinde dokunarak rota planlama (`plannedPath`)
/// - Canlı GPS takibi veya seçilen rotada simülasyonla yürüyüş/koşu
/// - `CalorieBurnRunDecorator` ile mesafe, tempo ve kiloya göre kalori hesabı
/// - Çevrimdışı yerel kayıt + PostGIS senkronizasyon durumu göstergesi
class RunTrackerView extends StatefulWidget {
  const RunTrackerView({super.key});

  @override
  State<RunTrackerView> createState() => _RunTrackerViewState();
}

class _RunTrackerViewState extends State<RunTrackerView>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RunProvider>().loadHistory();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<RunProvider>().refreshLocationAccess();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<RunProvider, ProgressProvider>(
      builder: (context, provider, settings, _) {
        final center = provider.currentPosition == null
            ? const LatLng(39.9334, 32.8597)
            : LatLng(
                provider.currentPosition!.latitude,
                provider.currentPosition!.longitude,
              );
        final weightKg = settings.weightKg ?? 75.0;
        final isMiles = settings.distanceUnit == 'mi';
        final distanceFactor = isMiles ? 0.621371 : 1.0;
        final paceFactor = isMiles ? 1.609344 : 1.0;

        // Determine which route metrics to show in the top Clay strip:
        // 1) Active/recent run, 2) Planned route preview, 3) Selected history run.
        final showPlannedPreview =
            !provider.isTracking &&
            provider.path.isEmpty &&
            provider.plannedPath.length >= 2;
        final selectedRun = provider.selectedHistoryRun;
        final showSelectedRun =
            !provider.isTracking &&
            provider.path.isEmpty &&
            !showPlannedPreview &&
            selectedRun != null;

        final displayedKm = showPlannedPreview
            ? provider.plannedDistanceKm
            : showSelectedRun
            ? selectedRun.distanceKm
            : provider.distanceKm;

        final displayedDuration = showSelectedRun
            ? selectedRun.duration
            : provider.duration;

        final displayedPace = showPlannedPreview
            ? 7.2
            : showSelectedRun
            ? selectedRun.avgPace
            : provider.pace;

        final displayedCalories = showPlannedPreview
            ? provider.caloriesFor(
                distanceKm: provider.plannedDistanceKm,
                weightKg: weightKg,
                paceMinPerKm: 7.5,
              )
            : showSelectedRun
            ? CalorieBurnRunDecorator(
                selectedRun,
                weightKg: weightKg,
              ).estimatedCalories
            : provider.caloriesFor(
                distanceKm: provider.distanceKm,
                weightKg: weightKg,
                paceMinPerKm: provider.pace > 0 ? provider.pace : 7.5,
              );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Koşu & Rota Takibi'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _ConnectionBadge(isConnected: provider.isBackendConnected),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.clayBorder, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.clayShadowDark,
                          offset: Offset(0, 10),
                          blurRadius: 22,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(21),
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: center,
                              initialZoom: 14,
                              backgroundColor: AppColors.primaryBackground,
                              onTap: (_, point) =>
                                  provider.addPlannedPoint(point),
                            ),
                            children: [
                              ColorFiltered(
                                colorFilter: const ColorFilter.matrix([
                                  0.12, 0.12, 0.12, 0, 13, //
                                  0.12, 0.12, 0.12, 0, 13, //
                                  0.12, 0.12, 0.12, 0, 13, //
                                  0, 0, 0, 1, 0, //
                                ]),
                                child: TileLayer(
                                  urlTemplate:
                                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.fittrack.app',
                                ),
                              ),
                              if (selectedRun != null &&
                                  selectedRun.path.length > 1)
                                PolylineLayer(
                                  polylines: [
                                    Polyline(
                                      points: selectedRun.path,
                                      strokeWidth: 4.5,
                                      color: AppColors.accentRed,
                                    ),
                                  ],
                                ),
                              if (provider.plannedPath.length > 1)
                                PolylineLayer(
                                  polylines: [
                                    Polyline(
                                      points: provider.plannedPath,
                                      strokeWidth: 4,
                                      color: AppColors.primaryText.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ],
                                ),
                              if (provider.path.length > 1)
                                PolylineLayer(
                                  polylines: [
                                    Polyline(
                                      points: provider.path,
                                      strokeWidth: 5.5,
                                      color: AppColors.accentLime,
                                    ),
                                  ],
                                ),
                              MarkerLayer(
                                markers: [
                                  for (
                                    var i = 0;
                                    i < provider.plannedPath.length;
                                    i++
                                  )
                                    Marker(
                                      point: provider.plannedPath[i],
                                      width: 24,
                                      height: 24,
                                      child: _WaypointDot(
                                        index: i,
                                        total: provider.plannedPath.length,
                                      ),
                                    ),
                                  if (provider.currentPosition != null)
                                    Marker(
                                      point: center,
                                      width: 28,
                                      height: 28,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.accentLime
                                              .withValues(alpha: 0.22),
                                        ),
                                        child: const Icon(
                                          Icons.my_location,
                                          color: AppColors.accentLime,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const RichAttributionWidget(
                                attributions: [
                                  TextSourceAttribution(
                                    '© OpenStreetMap contributors',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (!provider.isTracking &&
                              provider.plannedPath.isEmpty &&
                              selectedRun == null)
                            Positioned(
                              top: 10,
                              left: 10,
                              child: _MapOverlayPill(
                                icon: Icons.touch_app_outlined,
                                label: 'Haritaya dokunarak rota çiz',
                              ),
                            ),
                          if (selectedRun != null && !provider.isTracking)
                            Positioned(
                              top: 10,
                              left: 10,
                              child: _MapOverlayPill(
                                icon: Icons.route,
                                label: 'Geçmiş Rota Önizleme',
                                accent: AppColors.accentRed,
                                onTap: () => provider.selectHistoryRun(null),
                                trailingIcon: Icons.close,
                              ),
                            ),
                          if (provider.plannedPath.isNotEmpty &&
                              !provider.isTracking)
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _MapOverlayPill(
                                    icon: Icons.undo,
                                    label: 'Geri Al',
                                    onTap: provider.undoPlannedPoint,
                                  ),
                                  const SizedBox(width: 6),
                                  _MapOverlayPill(
                                    icon: Icons.delete_outline,
                                    label: 'Temizle',
                                    accent: AppColors.accentRed,
                                    onTap: provider.clearPlannedPath,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClayContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        borderRadius: 20,
                        accentGlow: provider.isTracking
                            ? AppColors.accentLime
                            : null,
                        child: Column(
                          children: [
                            if (showPlannedPreview)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Planlanan Rota (${provider.plannedPath.length} nokta)',
                                  style: const TextStyle(
                                    color: AppColors.accentLime,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            Row(
                              children: [
                                Expanded(
                                  child: _RunMetric(
                                    label: 'Mesafe',
                                    value:
                                        '${(displayedKm * distanceFactor).toStringAsFixed(2)} ${settings.distanceUnit}',
                                  ),
                                ),
                                Expanded(
                                  child: _RunMetric(
                                    label: 'Süre',
                                    value: _formatDuration(displayedDuration),
                                  ),
                                ),
                                Expanded(
                                  child: _RunMetric(
                                    label: 'Tempo',
                                    value: displayedKm == 0 || displayedPace == 0
                                        ? '--'
                                        : '${(displayedPace * paceFactor).toStringAsFixed(1)} dk',
                                  ),
                                ),
                                Expanded(
                                  child: _RunMetric(
                                    label: 'Kalori',
                                    value: '$displayedCalories kcal',
                                    valueColor: AppColors.accentRed,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (provider.isTracking)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accentRed,
                            foregroundColor: AppColors.primaryText,
                          ),
                          onPressed: provider.isLoading
                              ? null
                              : provider.stopRun,
                          icon: provider.isLoading
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.stop),
                          label: Text(
                            provider.isLoading
                                ? 'Rota kaydediliyor...'
                                : provider.isSimulating
                                ? 'Yürüyüşü Bitir ve Kaydet'
                                : 'Koşuyu Bitir',
                          ),
                        )
                      else if (provider.plannedPath.length >= 2)
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: FilledButton.icon(
                                onPressed: provider.isLoading
                                    ? null
                                    : provider.startPlannedWalk,
                                icon: const Icon(Icons.directions_walk),
                                label: const Text('Rotada Yürü'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryText,
                                  side: const BorderSide(
                                    color: AppColors.clayBorder,
                                  ),
                                  minimumSize: const Size.fromHeight(50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: provider.isLoading
                                    ? null
                                    : provider.startRun,
                                icon: const Icon(Icons.gps_fixed, size: 18),
                                label: const Text('GPS'),
                              ),
                            ),
                          ],
                        )
                      else
                        FilledButton.icon(
                          onPressed: provider.isLoading
                              ? null
                              : provider.startRun,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('GPS ile Koşuyu Başlat'),
                        ),
                      if (provider.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            provider.error!,
                            style: const TextStyle(
                              color: AppColors.accentRed,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (!provider.locationServicesEnabled)
                        TextButton.icon(
                          onPressed: provider.openLocationSettings,
                          icon: const Icon(Icons.location_searching),
                          label: const Text('Konum Ayarlarını Aç'),
                        )
                      else if (provider.locationPermission ==
                              LocationPermission.deniedForever &&
                          !kIsWeb)
                        TextButton.icon(
                          onPressed: provider.openAppSettings,
                          icon: const Icon(Icons.settings),
                          label: const Text('Uygulama Ayarlarını Aç'),
                        )
                      else if (provider.locationPermission ==
                          LocationPermission.denied)
                        TextButton.icon(
                          onPressed: provider.startRun,
                          icon: const Icon(Icons.location_on_outlined),
                          label: const Text('Konum İzni Ver'),
                        ),
                      const SizedBox(height: 16),
                      ClaySectionHeader(
                        title: 'Geçmiş Koşular',
                        subtitle: provider.history.isEmpty
                            ? 'Haritaya dokunarak ilk rotanı oluşturabilirsin'
                            : 'Haritada görmek için bir koşuya dokun',
                      ),
                      const SizedBox(height: 10),
                      if (provider.history.isEmpty)
                        const ClayContainer(
                          borderRadius: 18,
                          child: Row(
                            children: [
                              Icon(
                                Icons.directions_run,
                                color: AppColors.mutedText,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Henüz kayıtlı rota yok. Haritada en az 2 nokta seçip "Rotada Yürü" ile test edebilir veya GPS ile koşu başlatabilirsin.',
                                  style: TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final run in provider.history) ...[
                          _HistoryRunCard(
                            run: run,
                            weightKg: weightKg,
                            distanceUnit: settings.distanceUnit,
                            distanceFactor: distanceFactor,
                            paceFactor: paceFactor,
                            isSelected: selectedRun?.id == run.id,
                            onTap: () {
                              provider.selectHistoryRun(run);
                              if (run.path.isNotEmpty) {
                                _mapController.move(run.path.first, 14.5);
                              }
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) =>
      '${duration.inMinutes.remainder(60).toString().padLeft(2, '0')}:${duration.inSeconds.remainder(60).toString().padLeft(2, '0')}';
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({required this.isConnected});

  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final color = isConnected ? AppColors.accentLime : AppColors.mutedText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isConnected
              ? AppColors.accentLime.withValues(alpha: 0.45)
              : AppColors.clayBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            isConnected ? 'PostGIS Bağlı' : 'Yerel Mod',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapOverlayPill extends StatelessWidget {
  const _MapOverlayPill({
    required this.icon,
    required this.label,
    this.accent = AppColors.primaryText,
    this.onTap,
    this.trailingIcon,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback? onTap;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.clayBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 13, color: accent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WaypointDot extends StatelessWidget {
  const _WaypointDot({required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final isStart = index == 0;
    final isEnd = index == total - 1 && total > 1;
    final color = isStart
        ? AppColors.accentLime
        : isEnd
        ? AppColors.accentRed
        : AppColors.primaryText;
    return Center(
      child: Container(
        width: isStart || isEnd ? 15 : 10,
        height: isStart || isEnd ? 15 : 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: AppColors.primaryBackground, width: 2),
        ),
      ),
    );
  }
}

class _HistoryRunCard extends StatelessWidget {
  const _HistoryRunCard({
    required this.run,
    required this.weightKg,
    required this.distanceUnit,
    required this.distanceFactor,
    required this.paceFactor,
    required this.isSelected,
    required this.onTap,
  });

  final RunRouteModel run;
  final double weightKg;
  final String distanceUnit;
  final double distanceFactor;
  final double paceFactor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final decorated = CalorieBurnRunDecorator(run, weightKg: weightKg);
    final mins = run.duration.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final secs = run.duration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final dateText = run.createdAt.toLocal().toString().split(' ').first;

    return ClayContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      color: isSelected ? AppColors.surfaceElevated : AppColors.surface,
      borderColor: isSelected ? AppColors.accentLime : AppColors.clayBorder,
      accentGlow: isSelected ? AppColors.accentLime : null,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: (isSelected ? AppColors.accentLime : AppColors.accentRed)
                  .withValues(alpha: 0.14),
            ),
            child: Icon(
              run.avgPace >= 9.5 ? Icons.directions_walk : Icons.directions_run,
              color: isSelected ? AppColors.accentLime : AppColors.accentRed,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${(run.distanceKm * distanceFactor).toStringAsFixed(2)} $distanceUnit · $mins:$secs',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${decorated.activityLabel} · ${(run.avgPace * paceFactor).toStringAsFixed(1)} dk/$distanceUnit · $dateText',
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accentRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${decorated.estimatedCalories} kcal',
              style: const TextStyle(
                color: AppColors.accentRed,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RunMetric extends StatelessWidget {
  const _RunMetric({
    required this.label,
    required this.value,
    this.valueColor = AppColors.primaryText,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: valueColor,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ],
  );
}
