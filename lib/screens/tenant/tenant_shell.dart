import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/app_navigation.dart';
import '../../controllers/rooms_controller.dart';
import '../../models/app_user.dart';
import '../../services/room_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tab_transition_stack.dart';
import 'notifications_screen.dart';
import 'my_balance_screen.dart';

/// Tenant interface with two tabs: My Balance and Notifications.
class TenantShell extends StatelessWidget {
  const TenantShell({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<AppNavigation>();

    return ChangeNotifierProvider<RoomsController>(
      create: (ctx) =>
          RoomsController(RoomRepository().watchTenantRooms(user.email)),
      child: Scaffold(
        body: TabTransitionStack(
          index: nav.tenantTab,
          children: [
            MyBalanceScreen(user: user),
            NotificationsScreen(email: user.email),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.border)),
          ),
          child: NavigationBar(
          selectedIndex: nav.tenantTab,
          onDestinationSelected: nav.setTenantTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'My Balance',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications_rounded),
              label: 'Notifications',
            ),
          ],
          ),
        ),
      ),
    );
  }
}
