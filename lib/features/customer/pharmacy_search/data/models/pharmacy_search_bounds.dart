import 'dart:math' as math;

class PharmacySearchBounds {
  final double minLatitude;
  final double maxLatitude;
  final double minLongitude;
  final double maxLongitude;

  const PharmacySearchBounds({
    required this.minLatitude,
    required this.maxLatitude,
    required this.minLongitude,
    required this.maxLongitude,
  });

  factory PharmacySearchBounds.around({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) {
    const kilometersPerLatitudeDegree = 111.32;
    final latitudeDelta = radiusKm / kilometersPerLatitudeDegree;
    final latitudeRadians = latitude * math.pi / 180;
    final longitudeScale = math.cos(latitudeRadians).abs();
    final longitudeDelta = longitudeScale < 0.000001
        ? 180.0
        : radiusKm / (kilometersPerLatitudeDegree * longitudeScale);

    return PharmacySearchBounds(
      minLatitude: (latitude - latitudeDelta).clamp(-90, 90).toDouble(),
      maxLatitude: (latitude + latitudeDelta).clamp(-90, 90).toDouble(),
      minLongitude: (longitude - longitudeDelta).clamp(-180, 180).toDouble(),
      maxLongitude: (longitude + longitudeDelta).clamp(-180, 180).toDouble(),
    );
  }
}
