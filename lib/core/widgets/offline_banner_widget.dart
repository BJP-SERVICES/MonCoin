import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_colors.dart';
import '../services/connectivity_service.dart';
import '../providers/app_providers.dart';

/// Indicateur de connectivité discret, moderne et non bloquant.
/// Flotte en haut de l'écran avec effet translucide sans gêner la navigation.
class OfflineBannerWidget extends ConsumerStatefulWidget {
  const OfflineBannerWidget({super.key});

  @override
  ConsumerState<OfflineBannerWidget> createState() => _OfflineBannerWidgetState();
}

class _OfflineBannerWidgetState extends ConsumerState<OfflineBannerWidget> {
  bool _wasOffline = false;
  bool _showBackOnline = false;
  Timer? _backOnlineTimer;

  @override
  void dispose() {
    _backOnlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectivityAsync = ref.watch(connectivityStreamProvider);

    return connectivityAsync.when(
      data: (isOnline) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(isOnlineProvider.notifier).state = isOnline;
        });

        // Détection de la reconnexion pour afficher brièvement un message positif
        if (_wasOffline && isOnline && !_showBackOnline) {
          _wasOffline = false;
          _showBackOnline = true;
          _backOnlineTimer?.cancel();
          _backOnlineTimer = Timer(const Duration(milliseconds: 2500), () {
            if (mounted) setState(() => _showBackOnline = false);
          });
        } else if (!isOnline) {
          _wasOffline = true;
          _showBackOnline = false;
        }

        final bool isVisible = !isOnline || _showBackOnline;

        return Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: IgnorePointer(
              // Totalement non-bloquant : les taps traversent sans entraver l'UI
              ignoring: true,
              child: AnimatedSlide(
                offset: isVisible ? Offset.zero : const Offset(0, -1.2),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: isVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: _showBackOnline
                                  ? AppColors.success.withValues(alpha: 0.88)
                                  : const Color(0xFF201A12).withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _showBackOnline
                                    ? Colors.white.withValues(alpha: 0.3)
                                    : AppColors.warning.withValues(alpha: 0.4),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showBackOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                                  color: _showBackOnline ? Colors.white : AppColors.accent,
                                  size: 14,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    _showBackOnline
                                        ? 'Connexion rétablie'
                                        : 'Mode hors-ligne • Données en cache',
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
