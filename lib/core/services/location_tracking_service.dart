import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

/// Handles rider GPS permissions, live location streaming, Maps launch, and phone dialing.
class LocationTrackingService {
  const LocationTrackingService();

  Future<bool> ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<Position?> getCurrentPosition() async {
    final granted = await ensureLocationPermission();
    if (!granted) return null;
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    );
  }

  Stream<Position> watchRiderPosition({int distanceFilterMeters = 15}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    );
  }

  Future<bool> openMapsNavigation({
    required double latitude,
    required double longitude,
  }) async {
    final googleMapsUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
    );
    return launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
  }

  Future<bool> dialPhone(String phoneNumber) async {
    final cleaned = phoneNumber.trim();
    if (cleaned.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: cleaned);
    return launchUrl(uri);
  }
}
