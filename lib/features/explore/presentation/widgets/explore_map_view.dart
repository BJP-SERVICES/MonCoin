import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/models/place.dart';
import '../providers/explore_notifier.dart';

/// Centre géographique par défaut du Cameroun (Douala / Yaoundé)
const LatLng kDefaultCameroonCenter = LatLng(4.0511, 9.7679);

class ExploreMapView extends ConsumerStatefulWidget {
  final List<Place> places;

  const ExploreMapView({
    super.key,
    required this.places,
  });

  @override
  ConsumerState<ExploreMapView> createState() => _ExploreMapViewState();
}

class _ExploreMapViewState extends ConsumerState<ExploreMapView> {
  final MapController _mapController = MapController();
  MobiLocation? _userLocation;
  bool _locating = false;
  double _currentZoom = 13.5;

  @override
  void initState() {
    super.initState();
    // Centrage automatique immédiat sur la position GPS réelle de l'utilisateur
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoCenterOnUserLocation();
    });
  }

  Future<void> _autoCenterOnUserLocation() async {
    if (!mounted) return;
    setState(() => _locating = true);
    try {
      final loc = await LocationService.instance.getCurrentLocation();
      if (loc != null && mounted) {
        setState(() => _userLocation = loc);
        _mapController.move(LatLng(loc.latitude, loc.longitude), 13.5);
      } else if (widget.places.isNotEmpty && mounted) {
        final first = widget.places.firstWhere(
          (p) => p.latitude != null && p.longitude != null,
          orElse: () => widget.places.first,
        );
        if (first.latitude != null && first.longitude != null) {
          _mapController.move(LatLng(first.latitude!, first.longitude!), 13.5);
        }
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _zoomIn() {
    _currentZoom = (_currentZoom + 1).clamp(4.0, 18.0);
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  void _zoomOut() {
    _currentZoom = (_currentZoom - 1).clamp(4.0, 18.0);
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  Color _getCategoryColor(Place place) {
    final catId = place.categoryId;
    final slug = place.category?.slug.toLowerCase() ?? '';

    if (catId == 1 || slug.contains('restau')) {
      return const Color(0xFFFF6B35); // Restaurant (Orange)
    } else if (catId == 8 || slug.contains('nature') || slug.contains('loisir')) {
      return const Color(0xFF2ECC71); // Loisirs & Nature (Vert)
    } else if (catId == 4 || slug.contains('plage')) {
      return const Color(0xFF00A8FF); // Plages & Détente (Bleu Cyan)
    } else if (slug.contains('hotel') || slug.contains('hebergement')) {
      return const Color(0xFF34495E); // Hôtels (Bleu nuit)
    } else {
      return const Color(0xFF9B59B6); // Culture & Tourisme (Violet)
    }
  }

  IconData _getCategoryIcon(Place place) {
    final catId = place.categoryId;
    final slug = place.category?.slug.toLowerCase() ?? '';

    if (catId == 1 || slug.contains('restau')) {
      return Icons.restaurant_rounded;
    } else if (catId == 8 || slug.contains('nature') || slug.contains('loisir')) {
      return Icons.forest_rounded;
    } else if (catId == 4 || slug.contains('plage')) {
      return Icons.beach_access_rounded;
    } else if (slug.contains('hotel') || slug.contains('hebergement')) {
      return Icons.hotel_rounded;
    } else {
      return Icons.attractions_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final selectedPlace = state.selectedPlaceOnMap;

    // Filtrer les lieux avec coordonnées GPS valides
    final mappablePlaces = widget.places
        .where((p) => p.latitude != null && p.longitude != null)
        .toList();

    // Déterminer le centre initial de la carte
    LatLng initialCenter = _userLocation != null
        ? LatLng(_userLocation!.latitude, _userLocation!.longitude)
        : (mappablePlaces.isNotEmpty
            ? LatLng(mappablePlaces.first.latitude!, mappablePlaces.first.longitude!)
            : kDefaultCameroonCenter);

    return Stack(
      children: [
        // ── Carte OpenStreetMap via flutter_map ─────────────
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: _currentZoom,
            minZoom: 4.0,
            maxZoom: 18.0,
            onPositionChanged: (pos, _) {
              _currentZoom = pos.zoom;
            },
            onTap: (_, __) {
              if (selectedPlace != null) {
                ref.read(exploreProvider.notifier).selectPlaceOnMap(null);
              }
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.mobi.cm',
            ),
            MarkerLayer(
              markers: [
                // ── Marqueur de la position de l'utilisateur ──
                if (_userLocation != null)
                  Marker(
                    point: LatLng(_userLocation!.latitude, _userLocation!.longitude),
                    width: 36,
                    height: 36,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blue.withValues(alpha: 0.25),
                      ),
                      child: Center(
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.blueAccent,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 6),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // ── Marqueurs des lieux MOBI différenciés par catégorie ──
                ...mappablePlaces.map((place) {
                  final isSelected = selectedPlace?.id == place.id;
                  final categoryColor = _getCategoryColor(place);
                  final categoryIcon = _getCategoryIcon(place);

                  return Marker(
                    point: LatLng(place.latitude!, place.longitude!),
                    width: isSelected ? 52 : 42,
                    height: isSelected ? 52 : 42,
                    child: GestureDetector(
                      onTap: () {
                        ref.read(exploreProvider.notifier).selectPlaceOnMap(place);
                        _mapController.move(
                          LatLng(place.latitude!, place.longitude!),
                          14.5,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.accent : categoryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: isSelected ? 3 : 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: isSelected ? 10 : 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          isSelected ? Icons.star_rounded : categoryIcon,
                          color: Colors.white,
                          size: isSelected ? 28 : 20,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),

        // ── Commandes de Zoom Tactiles (+ / -) ─────────────
        Positioned(
          right: 16,
          top: 16,
          child: Column(
            children: [
              FloatingActionButton.small(
                heroTag: 'map_zoom_in_btn',
                backgroundColor: Theme.of(context).colorScheme.surface,
                foregroundColor: AppColors.textPrimary,
                elevation: 3,
                onPressed: _zoomIn,
                child: const Icon(Icons.add_rounded),
              ),
              const SizedBox(height: 8),
              FloatingActionButton.small(
                heroTag: 'map_zoom_out_btn',
                backgroundColor: Theme.of(context).colorScheme.surface,
                foregroundColor: AppColors.textPrimary,
                elevation: 3,
                onPressed: _zoomOut,
                child: const Icon(Icons.remove_rounded),
              ),
            ],
          ),
        ),

        // ── Bouton Recentrage Position Utilisateur ─────────
        Positioned(
          right: 16,
          bottom: selectedPlace != null ? 210 : 24,
          child: FloatingActionButton.small(
            heroTag: 'my_location_btn',
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: AppColors.primary,
            elevation: 3,
            onPressed: _locating ? null : _autoCenterOnUserLocation,
            child: _locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
          ),
        ),

        // ── Fiche d'aperçu du lieu sélectionné (Bottom Card) ──
        if (selectedPlace != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: _PlacePreviewCard(
              place: selectedPlace,
              userLocation: _userLocation,
              onClose: () =>
                  ref.read(exploreProvider.notifier).selectPlaceOnMap(null),
              onTap: () =>
                  context.push(RouteNames.placeDetailPath(selectedPlace.id)),
            ),
          ),
      ],
    );
  }
}

/// Carte d'aperçu d'un lieu au clic sur un marqueur
class _PlacePreviewCard extends StatelessWidget {
  final Place place;
  final MobiLocation? userLocation;
  final VoidCallback onClose;
  final VoidCallback onTap;

  const _PlacePreviewCard({
    required this.place,
    this.userLocation,
    required this.onClose,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Calcul de la distance réelle si position disponible
    String? distanceText;
    if (userLocation != null && place.latitude != null && place.longitude != null) {
      final meters = LocationService.instance.calculateDistanceMeters(
        userLocation!.latitude,
        userLocation!.longitude,
        place.latitude!,
        place.longitude!,
      );
      distanceText = LocationService.instance.formatDistance(meters);
    }

    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Miniature
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: place.coverImageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: place.coverImageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(color: AppColors.neutral200),
                              errorWidget: (_, __, ___) => _buildPlaceholder(),
                            )
                          : _buildPlaceholder(),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Détails
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          place.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (place.category != null)
                          Text(
                            place.category!.nameFr,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textHint),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                place.city,
                                style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textHint),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (distanceText != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  distanceText,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Bouton Fermer
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Boutons Itinéraire & Détails
              Row(
                children: [
                  if (place.latitude != null && place.longitude != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.directions_rounded, size: 16),
                        label: const Text('Itinéraire', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () {
                          LocationService.instance.openDirections(
                            latitude: place.latitude!,
                            longitude: place.longitude!,
                            placeName: '${place.name}, ${place.city}',
                          );
                        },
                      ),
                    ),
                  if (place.latitude != null && place.longitude != null)
                    const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: const Text('Voir la fiche', style: TextStyle(fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: onTap,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.primary,
      child: const Center(
        child: Icon(Icons.place_rounded, color: Colors.white, size: 28),
      ),
    );
  }
}
