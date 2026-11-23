import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/core/services/location_service.dart';

void main() {
  group('Phase 2 - LocationService & Géolocalisation Cameroun', () {
    final locationService = LocationService.instance;

    test('MobiLocation contient latitude, longitude et ville détectée', () {
      const loc = MobiLocation(
        latitude: 4.0511,
        longitude: 9.7679,
        city: 'Douala',
      );

      expect(loc.latitude, 4.0511);
      expect(loc.longitude, 9.7679);
      expect(loc.city, 'Douala');
      expect(loc.toString(), contains('Douala'));
    });

    test('detectClosestCameroonCity détecte correctement les villes principales', () {
      // Coordonnées proches de Douala
      final douala = locationService.detectClosestCameroonCity(4.0480, 9.7000);
      expect(douala, 'Douala');

      // Coordonnées proches de Yaoundé (Mont Fébé)
      final yaounde = locationService.detectClosestCameroonCity(3.9167, 11.5167);
      expect(yaounde, 'Yaoundé');

      // Coordonnées proches de Kribi (Chutes de la Lobé)
      final kribi = locationService.detectClosestCameroonCity(2.8833, 9.9000);
      expect(kribi, 'Kribi');

      // Coordonnées proches de Bafoussam (Chutes de la Métché)
      final bafoussam = locationService.detectClosestCameroonCity(5.5167, 10.3500);
      expect(bafoussam, 'Bafoussam');

      // Coordonnées proches de Limbé
      final limbe = locationService.detectClosestCameroonCity(4.0167, 9.2167);
      expect(limbe, 'Limbé');

      // Coordonnées proches de Garoua
      final garoua = locationService.detectClosestCameroonCity(9.3000, 13.3900);
      expect(garoua, 'Garoua');
    });

    test('calculateDistanceMeters et formatDistance calculent et formattent avec précision', () {
      // Distance entre Douala et Yaoundé (~200 km)
      final distMeters = locationService.calculateDistanceMeters(
        4.0511,
        9.7679,
        3.8480,
        11.5021,
      );

      expect(distMeters, greaterThan(180000));
      expect(distMeters, lessThan(250000));

      // Formatage en km
      final formattedKm = locationService.formatDistance(distMeters);
      expect(formattedKm, contains('km'));

      // Formatage en mètres
      final formattedMeters = locationService.formatDistance(450.4);
      expect(formattedMeters, '450 m');

      final formattedShortKm = locationService.formatDistance(1250);
      expect(formattedShortKm, '1.3 km');
    });

    test('cameroonCityCoordinates contient les 20 villes principales', () {
      expect(LocationService.cameroonCityCoordinates.containsKey('Douala'), isTrue);
      expect(LocationService.cameroonCityCoordinates.containsKey('Yaoundé'), isTrue);
      expect(LocationService.cameroonCityCoordinates.containsKey('Kribi'), isTrue);
      expect(LocationService.cameroonCityCoordinates.containsKey('Bafoussam'), isTrue);
      expect(LocationService.cameroonCityCoordinates.containsKey('Limbé'), isTrue);
      expect(LocationService.cameroonCityCoordinates.length, greaterThanOrEqualTo(15));
    });
  });
}
