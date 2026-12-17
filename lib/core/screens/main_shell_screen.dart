import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../widgets/member_action_sheet.dart';
import '../widgets/mobi_logo.dart';
import '../widgets/offline_banner_widget.dart';
import '../widgets/responsive_container.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';

/// Shell principal — Bottom Navigation Bar sur mobile, NavigationRail sur Tablette/Ordinateur
class MainShellScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;
  const MainShellScreen({super.key, required this.navigationShell});

  void _handleNavTap(BuildContext context, bool isAuth, int index) {
    // L'onglet Publier (index 2) est réservé aux membres
    if (index == 2 && !isAuth) {
      MemberActionSheet.show(
        context,
        featureTitle: 'Publier une découverte',
      );
      return;
    }
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(isAuthenticatedProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!isMobile) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF5F6FA),
        body: Row(
          children: [
            _DesktopNavigationRail(
              selectedIndex: navigationShell.currentIndex,
              extended: isDesktop,
              onDestinationSelected: (idx) => _handleNavTap(context, isAuth, idx),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: Stack(
                children: [
                  navigationShell,
                  const OfflineBannerWidget(),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          navigationShell,
          const OfflineBannerWidget(),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: navigationShell.currentIndex,
        isAuthenticated: isAuth,
        onTap: (index) => _handleNavTap(context, isAuth, index),
      ),
    );
  }
}

// ── NavigationRail latérale pour Tablette & Ordinateur ──────────────
class _DesktopNavigationRail extends StatelessWidget {
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onDestinationSelected;

  const _DesktopNavigationRail({
    required this.selectedIndex,
    required this.extended,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return NavigationRail(
      extended: extended,
      minWidth: 76,
      minExtendedWidth: 210,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      indicatorColor: AppColors.primary.withValues(alpha: 0.14),
      selectedIconTheme: const IconThemeData(color: AppColors.primary),
      selectedLabelTextStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
        fontSize: 13,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w500,
        color: isDark ? Colors.white70 : AppColors.textSecondary,
        fontSize: 13,
      ),
      leading: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 16,
          horizontal: extended ? 14 : 8,
        ),
        child: extended
            ? MobiLogo.horizontal(size: 32, isDark: isDark)
            : const MobiLogo.mark(size: 36),
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: Text(AppStrings.navHome),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore_rounded),
          label: Text(AppStrings.navExplore),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.add_box_outlined),
          selectedIcon: Icon(Icons.add_box_rounded),
          label: Text(AppStrings.navPublish),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.emoji_events_outlined),
          selectedIcon: Icon(Icons.emoji_events_rounded),
          label: Text(AppStrings.navTop),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.person_outlined),
          selectedIcon: Icon(Icons.person_rounded),
          label: Text(AppStrings.navProfile),
        ),
      ],
    );
  }
}

// ── Bottom Navigation Bar personnalisée ─────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final bool isAuthenticated;
  final void Function(int) onTap;

  const _BottomNav({
    required this.currentIndex,
    required this.isAuthenticated,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                iconOut: Icons.home_outlined,
                label: AppStrings.navHome,
                selected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.explore_rounded,
                iconOut: Icons.explore_outlined,
                label: AppStrings.navExplore,
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _PublishItem(
                selected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.emoji_events_rounded,
                iconOut: Icons.emoji_events_outlined,
                label: AppStrings.navTop,
                selected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                iconOut: Icons.person_outlined,
                label: AppStrings.navProfile,
                selected: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData iconOut;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.iconOut,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? icon : iconOut,
              color: selected ? AppColors.primary : AppColors.neutral400,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppColors.primary : AppColors.neutral400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublishItem extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _PublishItem({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: AppColors.buttonShadow,
            ),
            child:
                const Icon(Icons.add_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 2),
          Text(
            AppStrings.navPublish,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight:
                  selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? AppColors.primary : AppColors.neutral400,
            ),
          ),
        ],
      ),
    );
  }
}
