
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class GpsLocationService {
  static final Geocoding _geocoding = Geocoding();

  /// Detect the phone's current GPS location.
  static Future<Position> getCurrentLocation() async {
    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Location is turned off. Please enable GPS on your phone.',
      );
    }

    LocationPermission permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission was denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission is permanently denied. '
        'Please enable it in app settings.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 30),
      ),
    );
  }

  /// Convert GPS coordinates into a readable address.
  static Future<Placemark?> getAddressFromCoordinates(
    Position position,
  ) async {
    try {
      final placemarks =
          await _geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        return null;
      }

      return placemarks.first;
    } catch (error) {
      throw Exception(
        'Could not retrieve address: $error',
      );
    }
  }

  /// Open app settings.
  static Future<bool> openAppSettings() async {
    return Geolocator.openAppSettings();
  }

  /// Open phone location settings.
  static Future<bool> openLocationSettings() async {
    return Geolocator.openLocationSettings();
  }
}
