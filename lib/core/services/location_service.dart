import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Result of a location fetch — carries either coordinates or a typed
/// [LocationError] so the UI can decide how to react without exception
/// handling.
class LocationResult {
  final double? latitude;
  final double? longitude;
  final LocationError? error;

  const LocationResult._({this.latitude, this.longitude, this.error});

  factory LocationResult.ok(double lat, double lng) =>
      LocationResult._(latitude: lat, longitude: lng);
  factory LocationResult.failed(LocationError e) =>
      LocationResult._(error: e);

  bool get hasCoordinates => latitude != null && longitude != null;
}

enum LocationError {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

extension LocationErrorMessage on LocationError {
  String get userMessage => switch (this) {
        LocationError.serviceDisabled =>
          'Location services are off. Turn them on in Settings.',
        LocationError.permissionDenied =>
          'Location permission was denied. SOS will continue without a location.',
        LocationError.permissionDeniedForever =>
          'Location permission is permanently denied. Enable it from your device Settings to send location.',
        LocationError.timeout =>
          'Couldn\'t get a location fix in time. SOS will continue without coordinates.',
        LocationError.unknown =>
          'Couldn\'t get your location. SOS will continue without coordinates.',
      };
}

/// Wraps `geolocator` so the rest of the app doesn't depend on the plugin
/// directly. Never returns a placeholder location — coordinates are either
/// real or absent.
class LocationService {
  const LocationService();

  /// Requests permission and fetches a single position with a short timeout.
  /// Returns a [LocationResult] whose `error` is set on failure.
  Future<LocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResult.failed(LocationError.serviceDisabled);
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return LocationResult.failed(LocationError.permissionDeniedForever);
      }
      if (permission == LocationPermission.denied) {
        return LocationResult.failed(LocationError.permissionDenied);
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      return LocationResult.ok(pos.latitude, pos.longitude);
    } on LocationServiceDisabledException {
      return LocationResult.failed(LocationError.serviceDisabled);
    } on PermissionDeniedException {
      return LocationResult.failed(LocationError.permissionDenied);
    } catch (_) {
      return LocationResult.failed(LocationError.unknown);
    }
  }
}

final locationServiceProvider =
    Provider<LocationService>((ref) => const LocationService());
