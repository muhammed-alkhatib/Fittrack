import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fittrack_app/core/patterns/creational/api_client_singleton.dart';
import 'package:fittrack_app/core/patterns/structural/run_decorator.dart';
import 'package:fittrack_app/models/run_route_model.dart';
import 'package:fittrack_app/providers/progress_provider.dart';
import 'package:fittrack_app/providers/run_provider.dart';
import 'package:fittrack_app/services/local_fitness_store.dart';
import 'package:fittrack_app/services/run_postgis_service.dart';
import 'package:fittrack_app/views/run_tracker/run_tracker_view.dart';

class _OfflineRunService extends RunPostGisService {
  @override
  Future<List<RunRouteModel>> getRunHistory() async {
    throw const ApiException('Offline test', isConnectionError: true);
  }

  @override
  Future<void> saveRunRoute(
    List<LatLng> path,
    double avgPace,
    Duration duration,
  ) async {
    throw const ApiException('Offline test', isConnectionError: true);
  }
}

void main() {
  test('CalorieBurnRunDecorator calculates calories and activity label', () {
    final run = RunRouteModel(
      id: 1,
      path: const [LatLng(39.9334, 32.8597), LatLng(39.9434, 32.8597)],
      distanceKm: 2.0,
      avgPace: 6.0,
      duration: const Duration(minutes: 12),
      createdAt: DateTime(2026, 12, 14),
    );

    final decorated = CalorieBurnRunDecorator(run, weightKg: 80);
    expect(decorated.estimatedCalories, (80 * 2.0 * 1.036).round());
    expect(decorated.activityLabel, 'Hızlı Koşu');
  });

  test('RunProvider plans routes and saves locally when backend is offline', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalFitnessStore.create();
    final provider = RunProvider(
      service: _OfflineRunService(),
      store: store,
    );

    await provider.loadHistory();
    expect(provider.isBackendConnected, isFalse);
    expect(provider.error, isNull);

    provider.addPlannedPoint(const LatLng(39.9334, 32.8597));
    provider.addPlannedPoint(const LatLng(39.9384, 32.8597));
    expect(provider.plannedPath.length, 2);
    expect(provider.plannedDistanceKm, greaterThan(0.4));

    provider.startPlannedWalk();
    expect(provider.isTracking, isTrue);
    expect(provider.isSimulating, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 800));
    await provider.stopRun();

    expect(provider.isTracking, isFalse);
    expect(provider.history.length, 1);
    expect(provider.error, isNull);

    final savedRuns = await store.loadRunHistory();
    expect(savedRuns.length, 1);
  });

  testWidgets('RunTrackerView shows Yerel Mod without XMLHttpRequest error', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalFitnessStore.create();
    final runProvider = RunProvider(
      service: _OfflineRunService(),
      store: store,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => ProgressProvider(store: store),
            ),
            ChangeNotifierProvider.value(value: runProvider),
          ],
          child: const RunTrackerView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Koşu & Rota Takibi'), findsOneWidget);
    expect(find.text('Yerel Mod'), findsOneWidget);
    expect(find.textContaining('XMLHttpRequest'), findsNothing);
    expect(find.text('Kalori'), findsOneWidget);
  });
}
