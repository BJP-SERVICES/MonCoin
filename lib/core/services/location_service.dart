import 'package:geolocator/geolocator.dart';

/// Coordonnées GPS avec informations de statut.
class MobiLocation {
  final double latitude;
  final double longitude;

  const MobiLocation({required this.latitude, required this.longitude});

  @override
  String toString() => '$latitude, $longitude';
}

/// Service de gestion de la géolocalisation GPS dans MOBI.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  /// Demande la permission et récupère la position actuelle.
  /// Retourne null si la permission est refusée ou les services désactivés.
  Future<MobiLocation?> getCurrentLocation() async {
    // 1. Vérifier si les services de localisation sont activés
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    // 2. Vérifier et demander la permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    // 3. Obtenir la position actuelle avec une précision équilibrée pour économiser la batterie
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return MobiLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return null;
    }
  }
}
