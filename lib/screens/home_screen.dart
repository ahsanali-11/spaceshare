import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'admin_screen.dart';
import 'bookings_screen.dart';
import 'explore_screen.dart';
import 'owner_dashboard_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.user});
  final AppUser user;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    // pick bottom-nav tabs based on whether the account is admin, owner, or renter
    final activeUser = ref.watch(currentUserProvider) ?? widget.user;
    if (activeUser.role == UserRole.admin) {
      final pages = [const AdminScreen(), ProfileScreen(user: activeUser)];
      final safeIndex = index.clamp(0, pages.length - 1);
      return Scaffold(
        body: pages[safeIndex],
        bottomNavigationBar: NavigationBar(
          selectedIndex: safeIndex,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      );
    }

    final owner = activeUser.role == UserRole.owner;
    // Count pending requests for the badge even while the owner is on another tab.
    final pending = owner
        ? ref
                .watch(ownerBookingsProvider(activeUser.id))
                .valueOrNull
                ?.where((b) => b.status == BookingStatus.pending)
                .length ??
            0
        : 0;
    final pages = owner
        ? [
            OwnerDashboardScreen(user: activeUser),
            BookingsScreen(user: activeUser),
            ProfileScreen(user: activeUser),
          ]
        : [
            const ExploreScreen(),
            BookingsScreen(user: activeUser),
            ProfileScreen(user: activeUser),
          ];

    return Scaffold(
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: [
          NavigationDestination(
            icon: Icon(owner ? Icons.dashboard_outlined : Icons.search),
            label: owner ? 'Dashboard' : 'Explore',
          ),
          NavigationDestination(
            icon: Badge.count(
                count: pending,
                isLabelVisible: pending > 0,
                child: const Icon(Icons.calendar_month_outlined)),
            label: 'Bookings',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
