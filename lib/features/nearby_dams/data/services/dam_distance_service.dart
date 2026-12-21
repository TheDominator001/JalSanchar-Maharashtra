
import 'package:geolocator/geolocator.dart';

import '../models/dam_model.dart';

class DamDistanceResult {
  final DamModel dam;
  final double distanceKm;

  const DamDistanceResult({
    required this.dam,
    required this.distanceKm,
  });
}

class DamDistanceService {
  /// Calculates the distance between the user's location
  /// and a dam in kilometres.
  static double calculateDistanceKm({
    required double userLatitude,
    required double userLongitude,
    required double damLatitude,
    required double damLongitude,
  }) {
    final distanceInMeters = Geolocator.distanceBetween(
      userLatitude,
      userLongitude,
      damLatitude,
      damLongitude,
    );

    return distanceInMeters / 1000;
  }

  /// Returns dams with valid coordinates, sorted nearest first.
  static List<DamDistanceResult> sortByDistance({
    required double userLatitude,
    required double userLongitude,
    required List<DamModel> dams,
  }) {
    final results = <DamDistanceResult>[];

    for (final dam in dams) {
      if (!dam.hasCoordinates) continue;

      final latitude = dam.latitude;
      final longitude = dam.longitude;

      if (latitude == null || longitude == null) continue;

      final distance = calculateDistanceKm(
        userLatitude: userLatitude,
        userLongitude: userLongitude,
        damLatitude: latitude,
        damLongitude: longitude,
      );

      results.add(
        DamDistanceResult(
          dam: dam,
          distanceKm: distance,
        ),
      );
    }

    results.sort(
      (a, b) => a.distanceKm.compareTo(b.distanceKm),
    );

    return results;
  }

  /// Formats distance for display in the app.
  static String formatDistance(double distanceKm) {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).round()} m';
    }

    return '${distanceKm.toStringAsFixed(1)} km';
  }
}
