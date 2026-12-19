import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'explore_screen.dart';
import 'owner_dashboard_screen.dart';
import 'profile_screen.dart';
import 'bookings_screen.dart';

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
    final activeUser = ref.watch(currentUserProvider) ?? widget.user;
    final owner = activeUser.role == UserRole.owner;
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
          NavigationDestination(icon: Icon(owner ? Icons.dashboard_outlined : Icons.search),
              label: owner ? 'Dashboard' : 'Explore'),
          const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Bookings'),
          const NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
