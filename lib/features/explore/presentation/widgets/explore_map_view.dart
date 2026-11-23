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

/// Centre géographique par défaut du Cameroun (proche Yaoundé / Douala)
const LatLng kDefaultCameroonCenter = LatLng(3.8480, 11.5021);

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
  bool _locating = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final selectedPlace = state.selectedPlaceOnMap;

    // Filtrer les lieux avec coordonnées GPS valides
    final mappablePlaces = widget.places
        .where((p) => p.latitude != null && p.longitude != null)
        .toList();

    // Déterminer le centre initial de la carte
    LatLng initialCenter = kDefaultCameroonCenter;
    if (mappablePlaces.isNotEmpty) {
      initialCenter = LatLng(
        mappablePlaces.first.latitude!,
        mappablePlaces.first.longitude!,
      );
    }

    return Stack(
      children: [
        // ── Carte OpenStreetMap via flutter_map ─────────────
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 7.5,
            minZoom: 4.0,
            maxZoom: 18.0,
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
              markers: mappablePlaces.map((place) {
                final isSelected = selectedPlace?.id == place.id;
                return Marker(
                  point: LatLng(place.latitude!, place.longitude!),
                  width: isSelected ? 52 : 42,
                  height: isSelected ? 52 : 42,
                  child: GestureDetector(
                    onTap: () {
                      ref.read(exploreProvider.notifier).selectPlaceOnMap(place);
                      _mapController.move(
                        LatLng(place.latitude!, place.longitude!),
                        14.0,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.accent : AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        isSelected ? Icons.star_rounded : Icons.place_rounded,
                        color: Colors.white,
                        size: isSelected ? 28 : 22,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),

        // ── Bouton Recentrage Position Utilisateur ─────────
        Positioned(
          right: 16,
          bottom: selectedPlace != null ? 180 : 24,
          child: FloatingActionButton.small(
            heroTag: 'my_location_btn',
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: AppColors.primary,
            elevation: 3,
            onPressed: _locating ? null : _locateUser,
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
              onClose: () =>
                  ref.read(exploreProvider.notifier).selectPlaceOnMap(null),
              onTap: () =>
                  context.push(RouteNames.placeDetailPath(selectedPlace.id)),
            ),
          ),
      ],
    );
  }

  Future<void> _locateUser() async {
    setState(() => _locating = true);
    try {
      final loc = await LocationService.instance.getCurrentLocation();
      if (loc != null && mounted) {
        _mapController.move(LatLng(loc.latitude, loc.longitude), 13.0);
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }
}

/// Carte d'aperçu d'un lieu au clic sur un marqueur
class _PlacePreviewCard extends StatelessWidget {
  final Place place;
  final VoidCallback onClose;
  final VoidCallback onTap;

  const _PlacePreviewCard({
    required this.place,
    required this.onClose,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
          child: Row(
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
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.textHint),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            place.city,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textHint,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bouton Fermer & Flèche
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: onClose,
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
