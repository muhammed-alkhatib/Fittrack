import 'dart:convert';

import 'package:latlong2/latlong.dart';

class PostGisRouteAdapter {
  static List<List<double>> toCoordinates(List<LatLng> points) =>
      points.map((point) => [point.latitude, point.longitude]).toList();

  static String toWkt(List<LatLng> points) {
    String coords = points
        .map((p) => '${p.longitude} ${p.latitude}')
        .join(', ');
    return 'LINESTRING($coords)';
  }

  static List<LatLng> fromWkt(String wkt) {
    final content = wkt.substring(wkt.indexOf('(') + 1, wkt.lastIndexOf(')'));
    return content.split(',').map((pair) {
      final values = pair.trim().split(RegExp(r'\s+'));
      return LatLng(double.parse(values[1]), double.parse(values[0]));
    }).toList();
  }

  static List<LatLng> fromGeoJson(dynamic value) {
    final geoJson = value is String ? jsonDecode(value) as Map : value as Map;
    final coordinates = geoJson['coordinates'] as List<dynamic>;
    return coordinates
        .map(
          (point) => LatLng(
            (point[1] as num).toDouble(),
            (point[0] as num).toDouble(),
          ),
        )
        .toList();
  }
}
