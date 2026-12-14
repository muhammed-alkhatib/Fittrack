import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/patterns/creational/api_client_singleton.dart';
import '../core/patterns/structural/run_decorator.dart';
import '../models/run_route_model.dart';
import '../services/local_fitness_store.dart';
import '../services/run_postgis_service.dart';

/// MVVM ViewModel (`ChangeNotifier`) for Run Tracker & Spatial Route Planning.
///
/// Supports:
/// - Interactive tap-to-plot route planning (`plannedPath`)
/// - Real GPS tracking (`Geolocator`) and planned-route walk/run simulation
/// - Offline-first persistence via [LocalFitnessStore] with seamless
///   PostgreSQL/PostGIS synchronization via [RunPostGisService] when online
class RunProvider extends ChangeNotifier {
  RunProvider({RunPostGisService? service, LocalFitnessStore? store})
    : _service = service ?? RunPostGisService(),
      _store = store;

  final RunPostGisService _service;
  final LocalFitnessStore? _store;

  final List<LatLng> path = [];
  final List<LatLng> plannedPath = [];
  List<RunRouteModel> history = [];
  RunRouteModel? selectedHistoryRun;

  Position? currentPosition;
  StreamSubscription<Position>? _positionSubscription;
  Timer? _timer;
  Timer? _simulationTimer;
  final Stopwatch _stopwatch = Stopwatch();

  bool isLoading = false;
  bool isTracking = false;
  bool isSimulating = false;
  bool isBackendConnected = false;
  bool locationServicesEnabled = true;
  LocationPermission? locationPermission;
  String? error;

  List<LatLng> _simulationWaypoints = const [];
  int _simulationStepIndex = 0;
  Duration _simulatedElapsed = Duration.zero;

  double get distanceMeters => _computeDistanceMeters(path);
  double get distanceKm => distanceMeters / 1000;

  double get plannedDistanceMeters => _computeDistanceMeters(plannedPath);
  double get plannedDistanceKm => plannedDistanceMeters / 1000;

  Duration get duration => isSimulating ? _simulatedElapsed : _stopwatch.elapsed;

  double get pace => distanceMeters <= 0 || duration.inSeconds <= 0
      ? 0
      : duration.inSeconds / 60 / (distanceMeters / 1000);

  /// Calculates estimated calories burned using [CalorieBurnRunDecorator].
  int caloriesFor({
    required double distanceKm,
    required double weightKg,
    double paceMinPerKm = 7.5,
  }) => CalorieBurnRunDecorator.calculateCalories(
    distanceKm: distanceKm,
    weightKg: weightKg,
    avgPaceMinPerKm: paceMinPerKm,
  );

  static double _computeDistanceMeters(List<LatLng> points) {
    if (points.length < 2) return 0;
    var total = 0.0;
    const distance = Distance();
    for (var index = 1; index < points.length; index++) {
      total += distance.as(LengthUnit.Meter, points[index - 1], points[index]);
    }
    return total;
  }

  void addPlannedPoint(LatLng point) {
    if (isTracking) return;
    selectedHistoryRun = null;
    plannedPath.add(point);
    notifyListeners();
  }

  void undoPlannedPoint() {
    if (isTracking || plannedPath.isEmpty) return;
    plannedPath.removeLast();
    notifyListeners();
  }

  void clearPlannedPath() {
    if (isTracking) return;
    plannedPath.clear();
    notifyListeners();
  }

  void selectHistoryRun(RunRouteModel? run) {
    if (isTracking) return;
    selectedHistoryRun = selectedHistoryRun?.id == run?.id ? null : run;
    notifyListeners();
  }

  Future<void> refreshLocationAccess() async {
    try {
      locationServicesEnabled = await Geolocator.isLocationServiceEnabled();
      locationPermission = await Geolocator.checkPermission();
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  Future<void> openAppSettings() async {
    try {
      final opened = await Geolocator.openAppSettings();
      if (!opened) error = 'Uygulama ayarları açılamadı.';
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  Future<void> openLocationSettings() async {
    try {
      final opened = await Geolocator.openLocationSettings();
      if (!opened) error = 'Konum ayarları açılamadı.';
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  Future<void> loadHistory() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final remoteRuns = await _service.getRunHistory();
      history = remoteRuns;
      isBackendConnected = true;
      await _store?.saveRunHistory(remoteRuns);
    } on ApiException catch (apiError) {
      if (apiError.isConnectionError) {
        isBackendConnected = false;
        history = await _store?.loadRunHistory() ?? [];
      } else {
        error = apiError.message;
      }
    } catch (exception) {
      error = exception.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Starts real GPS tracking on the device.
  Future<void> startRun() async {
    error = null;
    selectedHistoryRun = null;
    try {
      locationServicesEnabled = await Geolocator.isLocationServiceEnabled();
      if (!locationServicesEnabled) {
        throw Exception('Koşuyu başlatmak için konum servisini açın.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      locationPermission = permission;
      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Konum izni kalıcı olarak reddedildi. Ayarlardan izin verin.',
        );
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Rota takibi için konum izni gerekli.');
      }
      path.clear();
      isSimulating = false;
      _stopwatch
        ..reset()
        ..start();
      isTracking = true;
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => notifyListeners(),
      );
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            (position) {
              currentPosition = position;
              path.add(LatLng(position.latitude, position.longitude));
              notifyListeners();
            },
            onError: (Object exception) {
              error = exception.toString();
              notifyListeners();
            },
          );
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
    }
    notifyListeners();
  }

  /// Walks/runs through the user's [plannedPath] step-by-step so routes can be
  /// previewed and tested cleanly on desktop/Chrome without moving physically.
  void startPlannedWalk() {
    if (plannedPath.length < 2 || isTracking) return;
    error = null;
    selectedHistoryRun = null;
    path.clear();

    _simulationWaypoints = _interpolateRoute(plannedPath);
    if (_simulationWaypoints.length < 2) return;

    _simulationStepIndex = 0;
    _simulatedElapsed = Duration.zero;
    isSimulating = true;
    isTracking = true;

    _advanceSimulationStep();
    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: 350),
      (_) => _advanceSimulationStep(),
    );
    notifyListeners();
  }

  void _advanceSimulationStep() {
    if (_simulationStepIndex >= _simulationWaypoints.length) {
      stopRun();
      return;
    }

    final point = _simulationWaypoints[_simulationStepIndex];
    path.add(point);
    currentPosition = Position(
      latitude: point.latitude,
      longitude: point.longitude,
      timestamp: DateTime.now(),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 2.4,
      speedAccuracy: 0,
    );

    // Simulate realistic brisk walk / light jog pace (~7.2 min/km).
    _simulatedElapsed = Duration(
      seconds: (distanceKm * 432).round().clamp(_simulationStepIndex * 2, 86400),
    );
    _simulationStepIndex++;
    notifyListeners();
  }

  List<LatLng> _interpolateRoute(List<LatLng> waypoints) {
    final samples = <LatLng>[];
    const distance = Distance();
    for (var i = 0; i < waypoints.length - 1; i++) {
      final start = waypoints[i];
      final end = waypoints[i + 1];
      final segmentMeters = distance.as(LengthUnit.Meter, start, end);
      final steps = (segmentMeters / 35).ceil().clamp(3, 18);
      for (var step = 0; step < steps; step++) {
        final t = step / steps;
        samples.add(
          LatLng(
            start.latitude + (end.latitude - start.latitude) * t,
            start.longitude + (end.longitude - start.longitude) * t,
          ),
        );
      }
    }
    samples.add(waypoints.last);
    return samples;
  }

  Future<void> stopRun() async {
    final wasSimulating = isSimulating;
    final recordedDuration = duration;
    isTracking = false;
    isSimulating = false;
    _stopwatch.stop();
    _timer?.cancel();
    _simulationTimer?.cancel();
    await _positionSubscription?.cancel();
    _positionSubscription = null;

    if (path.length >= 2) {
      isLoading = true;
      notifyListeners();

      final newRun = RunRouteModel(
        id: DateTime.now().millisecondsSinceEpoch,
        path: List<LatLng>.from(path),
        distanceKm: distanceKm,
        avgPace: pace,
        duration: recordedDuration,
        createdAt: DateTime.now(),
      );

      history = [newRun, ...history];
      selectedHistoryRun = newRun;
      if (wasSimulating) {
        plannedPath.clear();
      }
      await _store?.saveRunHistory(history);

      try {
        await _service.saveRunRoute(path, pace, recordedDuration);
        final remoteRuns = await _service.getRunHistory();
        history = remoteRuns;
        isBackendConnected = true;
        await _store?.saveRunHistory(remoteRuns);
      } on ApiException catch (apiError) {
        if (apiError.isConnectionError) {
          isBackendConnected = false;
        } else {
          error = apiError.message;
        }
      } catch (exception) {
        error = exception.toString();
      } finally {
        isLoading = false;
      }
    } else {
      error = 'Rotayı kaydetmek için en az 2 konum noktası gerekli.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _simulationTimer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }
}
