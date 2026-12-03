import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../mock/mock_store.dart';
import '../../models/app_user.dart';
import '../../services/room_repository.dart';
import 'my_balance_screen.dart';
import 'notifications_screen.dart';

/// Tenant interface with two tabs: My Balance and Notifications.
class TenantShell extends StatelessWidget {
  const TenantShell({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<AppNavigation>();

    return ChangeNotifierProvider<RoomsController>(
      create: (ctx) => RoomsController(
        RoomRepository().watchTenantRooms(user.email),
        mock: ctx.read<MockStore>(),
      ),
      child: Scaffold(
        body: IndexedStack(
          index: nav.tenantTab,
          children: [
            MyBalanceScreen(user: user),
            const NotificationsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: nav.tenantTab,
          onDestinationSelected: nav.setTenantTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'My Balance',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              label: 'Notifications',
            ),
          ],
        ),
      ),
    );
  }
}
