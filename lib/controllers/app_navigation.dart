import 'package:flutter/foundation.dart';

/// Remembers which bottom-navigation tab is open so that screens opened on
/// top of the tabs (for example the receipt) can send the user back to a tab.
class AppNavigation extends ChangeNotifier {
  int _landlordTab = 0;
  int _tenantTab = 0;

  /// 0 Home, 1 Rooms, 2 Readings, 3 Reminders.
  int get landlordTab => _landlordTab;

  /// 0 My Balance, 1 Notifications.
  int get tenantTab => _tenantTab;

  bool get canReturnToHome => _landlordTab != 0 || _tenantTab != 0;

  void setLandlordTab(int index) {
    if (index == _landlordTab) return;
    _landlordTab = index;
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
    notifyListeners();
  }
}
