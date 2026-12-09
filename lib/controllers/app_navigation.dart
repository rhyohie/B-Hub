import 'package:flutter/foundation.dart';

/// Status filter of the Rooms tab. Kept here so the dashboard tiles can open
/// the Rooms tab with a filter already applied.
enum RoomsFilter { all, unpaid, overdue, paid }

/// Remembers which bottom-navigation tab is open so that screens opened on
/// top of the tabs (for example the receipt) can send the user back to a tab.
class AppNavigation extends ChangeNotifier {
  int _landlordTab = 0;
  int _tenantTab = 0;

  /// 0 Home, 1 Rooms, 2 Readings, 3 Reminders.
  int get landlordTab => _landlordTab;

  /// 0 My Balance, 1 Notifications.
  int get tenantTab => _tenantTab;

  RoomsFilter _roomsFilter = RoomsFilter.all;

  RoomsFilter get roomsFilter => _roomsFilter;

  bool get canReturnToHome => _landlordTab != 0 || _tenantTab != 0;

  void setLandlordTab(int index) {
    if (index == _landlordTab) return;
    // Leaving the Rooms tab clears its filter so it opens on "All" next time.
    if (_landlordTab == 1) _roomsFilter = RoomsFilter.all;
    _landlordTab = index;
    notifyListeners();
  }

  /// Opens the Rooms tab, optionally with a status filter already selected.
  void openRooms([RoomsFilter filter = RoomsFilter.all]) {
    _roomsFilter = filter;
    _landlordTab = 1;
    notifyListeners();
  }

  void setRoomsFilter(RoomsFilter filter) {
    if (filter == _roomsFilter) return;
    _roomsFilter = filter;
    notifyListeners();
  }

  void setTenantTab(int index) {
    if (index == _tenantTab) return;
    _tenantTab = index;
    notifyListeners();
  }

  void returnToHomeTab() {
    if (!canReturnToHome) return;
    _landlordTab = 0;
    _tenantTab = 0;
    notifyListeners();
  }

  void reset() {
    _landlordTab = 0;
    _tenantTab = 0;
    _roomsFilter = RoomsFilter.all;
    notifyListeners();
  }
}
