import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Coordonnées GPS avec ville détectée et libellé.
class MobiLocation {
  final double latitude;
  final double longitude;
  final String? city;
  final String? address;

  const MobiLocation({
    required this.latitude,
    required this.longitude,
    this.city,
    this.address,
  });

  @override
  String toString() {
    if (city != null && city!.isNotEmpty) {
      return '$city (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})';
    }
    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }
}

/// Service de gestion de la géolocalisation GPS et cartographie dans MOBI.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  /// Villes principales du Cameroun avec leurs coordonnées centrales
  static const Map<String, List<double>> cameroonCityCoordinates = {
    'Douala': [4.0511, 9.7679],
    'Yaoundé': [3.8480, 11.5021],
    'Kribi': [2.9392, 9.9075],
    'Bafoussam': [5.4778, 10.4176],
    'Limbé': [4.0244, 9.2135],
    'Buea': [4.1534, 9.2435],
    'Garoua': [9.3014, 13.3977],
    'Maroua': [10.5906, 14.3159],
    'Bamenda': [5.9631, 10.1591],
    'Ngaoundéré': [7.3167, 13.5833],
    'Bertoua': [4.5773, 13.6846],
    'Ebolowa': [2.9167, 11.1500],
    'Dschang': [5.4439, 10.0531],
    'Foumban': [5.7278, 10.9000],
    'Edéa': [3.8000, 10.1333],
    'Kumba': [4.6364, 9.4469],
    'Nkongsamba': [4.9547, 9.9404],
    'Sangmélima': [2.6833, 11.9833],
    'Mbouda': [5.6269, 10.2558],
    'Loum': [4.7167, 9.7333],
  };

  /// Demande la permission et récupère la position actuelle avec détection de la ville.
  Future<MobiLocation?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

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

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final detectedCity = await detectCityFromCoordinates(
        position.latitude,
        position.longitude,
      );

      return MobiLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        city: detectedCity,
      );
    } catch (_) {
      // Fallback sur la dernière position connue
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          final city = detectClosestCameroonCity(last.latitude, last.longitude);
          return MobiLocation(
            latitude: last.latitude,
            longitude: last.longitude,
            city: city,
          );
        }
      } catch (_) {}
      return null;
    }
  }

  /// Détecte la ville camerounaise à partir des coordonnées GPS (Nominatim + Fallback géométrique)
  Future<String> detectCityFromCoordinates(double lat, double lng) async {
    // 1. Essai géocodage inverse en ligne (OpenStreetMap Nominatim)
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=12',
      );
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'MOBI_Cameroon_App/1.0'},
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null) {
          final cityCandidate = (address['city'] ??
              address['town'] ??
              address['municipality'] ??
              address['village'] ??
              address['state']) as String?;

          if (cityCandidate != null && cityCandidate.isNotEmpty) {
            // Vérifier si cette ville correspond à une de nos villes phares
            for (final key in cameroonCityCoordinates.keys) {
              if (cityCandidate.toLowerCase().contains(key.toLowerCase()) ||
                  key.toLowerCase().contains(cityCandidate.toLowerCase())) {
                return key;
              }
            }
            return cityCandidate;
          }
        }
      }
    } catch (_) {
      // Fallback local en cas d'absence d'Internet
    }

    // 2. Fallback détection de la ville la plus proche par distance euclidienne
    return detectClosestCameroonCity(lat, lng);
  }

  /// Calcule la ville camerounaise la plus proche des coordonnées GPS
  String detectClosestCameroonCity(double lat, double lng) {
    String closestCity = 'Douala';
    double minDistance = double.infinity;

    cameroonCityCoordinates.forEach((city, coords) {
      final dist = Geolocator.distanceBetween(lat, lng, coords[0], coords[1]);
      if (dist < minDistance) {
        minDistance = dist;
        closestCity = city;
      }
    });

    return closestCity;
  }

  /// Calcule la distance en mètres entre deux points
  double calculateDistanceMeters(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Formate une distance de manière conviviale (ex: "450 m" ou "3.2 km")
  String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.round()} m';
    }
    final km = distanceInMeters / 1000;
    return '${km.toStringAsFixed(1)} km';
  }

  /// Ouvre l'itinéraire GPS vers la destination dans l'application de navigation du téléphone
  Future<bool> openDirections({
    required double latitude,
    required double longitude,
    String? placeName,
  }) async {
    final query = placeName != null && placeName.isNotEmpty
        ? Uri.encodeComponent(placeName)
        : '$latitude,$longitude';

    // 1. Google Maps / Intent natif
    final googleMapsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&query=$query',
    );

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        return await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    // 2. URL de secours standard
    final fallbackUrl = Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude');
    try {
      if (await canLaunchUrl(fallbackUrl)) {
        return await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    return false;
  }
}
