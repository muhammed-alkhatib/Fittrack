import 'package:latlong2/latlong.dart';

class RunRouteModel {
  final int id;
  final int? userId;
  final List<LatLng> path;
  final double distanceKm;
  final double avgPace;
  final Duration duration;
  final DateTime createdAt;

  RunRouteModel({
    required this.id,
    this.userId,
    required this.path,
    required this.distanceKm,
    required this.avgPace,
    required this.duration,
    required this.createdAt,
  });

  factory RunRouteModel.fromJson(Map<String, dynamic> json) {
    final List<dynamic> pathList = json['path'] as List<dynamic>? ?? const [];
    return RunRouteModel(
      id: json['id'],
      userId: json['user_id'] ?? json['userId'],
      path: pathList.map((p) => LatLng(p[0], p[1])).toList(),
      distanceKm: (json['distance_km'] ?? json['distanceKm'] ?? 0).toDouble(),
      avgPace: (json['avg_pace'] ?? json['avgPace'] ?? 0).toDouble(),
      duration: Duration(
        seconds: json['duration_seconds'] ?? json['durationSeconds'] ?? 0,
      ),
      createdAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'path': path.map((p) => [p.latitude, p.longitude]).toList(),
      'distance_km': distanceKm,
      'avg_pace': avgPace,
      'duration_seconds': duration.inSeconds,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
