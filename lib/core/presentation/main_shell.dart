import 'package:flutter/material.dart';

import 'package:serveeasy_ios/features/auth/presentation/pages/auth_pages.dart';
import 'package:serveeasy_ios/features/bookings/presentation/pages/booking_pages.dart';
import 'package:serveeasy_ios/features/nearby/presentation/pages/nearby_map_page.dart';
import 'package:serveeasy_ios/features/services/presentation/pages/service_pages.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      ServiceListPage(),
      NearbyMapPage(),
      BookingsPage(),
      ProfilePage(),
    ];

    if (MediaQuery.sizeOf(context).width >= 600) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: Text('Services'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.map_outlined),
                  label: Text('Nearby'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: Text('Bookings'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  label: Text('Profile'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: pages[_index]),
          ],
        ),
      );
    }

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            label: 'Nearby',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
