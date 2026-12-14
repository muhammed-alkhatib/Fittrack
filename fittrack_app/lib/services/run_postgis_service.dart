import 'package:latlong2/latlong.dart';

import '../core/patterns/creational/api_client_singleton.dart';
import '../core/patterns/structural/postgis_route_adapter.dart';
import '../models/run_route_model.dart';

class RunPostGisService {
  final ApiClient _apiClient = ApiClient();

  Future<void> saveRunRoute(
    List<LatLng> path,
    double avgPace,
    Duration duration,
  ) async {
    if (path.length < 2) {
      throw const ApiException(
        'A run needs at least two GPS points to be saved.',
      );
    }
    try {
      await _apiClient.dio.post(
        '/runs',
        data: {
          'user_id': null,
          'coords': PostGisRouteAdapter.toCoordinates(path),
          'avg_pace': avgPace,
          'duration_seconds': duration.inSeconds,
        },
      );
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<List<RunRouteModel>> getRunHistory() async {
    try {
      final response = await _apiClient.dio.get('/runs');
      final rows = response.data as List;
      return rows.map((item) {
        final row = Map<String, dynamic>.from(item as Map);
        return RunRouteModel(
          id: (row['id'] as num).toInt(),
          userId: (row['user_id'] as num?)?.toInt(),
          path: PostGisRouteAdapter.fromGeoJson(row['route']),
          distanceKm:
              ((row['distance_meters'] as num?)?.toDouble() ?? 0) / 1000,
          avgPace: (row['avg_pace'] as num?)?.toDouble() ?? 0,
          duration: Duration(
            seconds: (row['duration_seconds'] as num?)?.toInt() ?? 0,
          ),
          createdAt:
              DateTime.tryParse(row['created_at']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();
    } catch (error) {
      throw ApiException.from(error);
    }
  }
}
