import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../services/room_repository.dart';
import 'dashboard_screen.dart';
import 'readings_screen.dart';
import 'reminders_screen.dart';
import 'rooms_screen.dart';

/// Landlord interface with the bottom navigation bar:
/// Home, Rooms, Readings, and Reminders.
class LandlordShell extends StatefulWidget {
  const LandlordShell({super.key, required this.user});

  final AppUser user;

  @override
  State<LandlordShell> createState() => _LandlordShellState();
}

class _LandlordShellState extends State<LandlordShell> {
  final RoomRepository _repo = RoomRepository();

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<AppNavigation>();

    return ChangeNotifierProvider<RoomsController>(
      // One shared Firestore listener for all four tabs.
      create: (ctx) => RoomsController(_repo.watchOwnerRooms(widget.user.uid)),
      child: Scaffold(
        // IndexedStack keeps every tab alive so typed readings are not lost
        // when the landlord switches tabs.
        body: IndexedStack(
          index: nav.landlordTab,
          children: [
            DashboardScreen(user: widget.user, repo: _repo),
            RoomsScreen(user: widget.user, repo: _repo),
            const ReadingsScreen(),
            RemindersScreen(ownerId: widget.user.uid),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: nav.landlordTab,
          onDestinationSelected: nav.setLandlordTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.meeting_room_outlined),
              selectedIcon: Icon(Icons.meeting_room_rounded),
              label: 'Rooms',
            ),
            NavigationDestination(
              icon: Icon(Icons.speed_outlined),
              selectedIcon: Icon(Icons.speed_rounded),
              label: 'Readings',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications_rounded),
              label: 'Reminders',
            ),
          ],
        ),
      ),
    );
  }
}
