import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../data/services/top_mobi_service.dart';
import '../providers/top_mobi_notifier.dart';

/// Feuille modale permettant de noter un lieu (1 à 5 étoiles) avec avis
class RatingSheet extends ConsumerStatefulWidget {
  final String placeId;
  final String placeName;
  final int? initialRating;
  final String? initialReview;

  const RatingSheet({
    super.key,
    required this.placeId,
    required this.placeName,
    this.initialRating,
    this.initialReview,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String placeId,
    required String placeName,
    int? initialRating,
    String? initialReview,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RatingSheet(
        placeId: placeId,
        placeName: placeName,
        initialRating: initialRating,
        initialReview: initialReview,
      ),
    );
  }

  @override
  ConsumerState<RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends ConsumerState<RatingSheet> {
  late int _rating;
  late final TextEditingController _reviewCtrl;
  bool _loading = false;

  static const List<String> _ratingLabels = [
    'Sélectionnez une note',
    'Décevant',
    'Moyen',
    'Bien',
    'Très bien',
    'Exceptionnel !'
  ];

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating ?? 5;
    _reviewCtrl = TextEditingController(text: widget.initialReview);
  }

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await TopMobiService.instance.ratePlace(
        placeId: widget.placeId,
        rating: _rating,
        reviewText: _reviewCtrl.text,
      );

      // Invalider les providers pour forcer le rafraîchissement
      ref.invalidate(placeRatingsProvider(widget.placeId));
      ref.invalidate(userRatingProvider(widget.placeId));
      ref.read(topMobiProvider.notifier).refresh();

      if (mounted) {
        Navigator.pop(context, true);
        MobiSnackbar.success(context, 'Merci ! Votre note a été enregistrée.');
      }
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(context, e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXxl),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.paddingPageH,
        AppDimensions.spacingM,
        AppDimensions.paddingPageH,
        bottom + AppDimensions.spacingXxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Poignée
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.neutral300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          // Titre
          Text(
            'Noter ${widget.placeName}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            _ratingLabels[_rating],
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          // Étoiles interactives (1 à 5)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starValue = index + 1;
              final isFilled = starValue <= _rating;

              return IconButton(
                iconSize: 42,
                splashRadius: 28,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                icon: Icon(
                  isFilled ? Icons.star_rounded : Icons.star_border_rounded,
                  color: isFilled ? AppColors.accent : AppColors.neutral300,
                ),
                onPressed: () => setState(() => _rating = starValue),
              );
            }),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          // Commentaire optionnel
          TextField(
            controller: _reviewCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: "Partagez votre avis ou conseil pour ce lieu (facultatif)...",
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),

          // Bouton Valider
          MobiButton(
            label: 'Enregistrer mon avis',
            icon: Icons.check_circle_outline_rounded,
            isLoading: _loading,
            onPressed: _loading ? null : _submit,
          ),
        ],
      ),
    );
  }
}
