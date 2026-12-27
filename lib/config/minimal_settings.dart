//
//  minimal_settings.dart
//
//  Persisted toggles for the minimal bot client. Decides which home entries,
//  account info and bottom-bar actions are shown, so the launcher can stay
//  lean without becoming bare. Backed by SharedPreferences; a ChangeNotifier
//  so the launcher and settings page rebuild when a switch changes.
//

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MinimalSettings extends ChangeNotifier {
  MinimalSettings._();

  /// Process-wide singleton; mirrors how the other small stores in this app
  /// are kept, so the launcher and the settings page share one state.
  static final MinimalSettings shared = MinimalSettings._();

  static const _kShowAccountCard = 'min.showAccountCard';
  static const _kShowPhone = 'min.showPhone';
  static const _kShowContactsEntry = 'min.showContactsEntry';
  static const _kShowProxyBarButton = 'min.showProxyBarButton';
  static const _kShowSwitchAccountBarButton = 'min.showSwitchAccountBar';
  static const _kShowExportEntry = 'min.showExportEntry';

  SharedPreferences? _prefs;

  bool _showAccountCard = true;
  bool _showPhone = false;
  bool _showContactsEntry = false;
  bool _showProxyBarButton = true;
  bool _showSwitchAccountBarButton = true;
  bool _showExportEntry = true;

  /// Show the account identity card on the home page.
  bool get showAccountCard => _showAccountCard;

  /// Show the phone number line inside the account card (off by default).
  bool get showPhone => _showPhone;

  /// Show the contacts entry on the home page (off by default).
  bool get showContactsEntry => _showContactsEntry;

  /// Show the proxy action in the bottom glass bar.
  bool get showProxyBarButton => _showProxyBarButton;

  /// Show the switch-account action in the bottom glass bar.
  bool get showSwitchAccountBarButton => _showSwitchAccountBarButton;

  /// Show the export-session entry in the settings page.
  bool get showExportEntry => _showExportEntry;

  /// Load persisted flags. Safe to call more than once; the second call no-ops.
  Future<void> ensureLoaded() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    _showAccountCard = _prefs!.getBool(_kShowAccountCard) ?? true;
    _showPhone = _prefs!.getBool(_kShowPhone) ?? false;
    _showContactsEntry = _prefs!.getBool(_kShowContactsEntry) ?? false;
    _showProxyBarButton = _prefs!.getBool(_kShowProxyBarButton) ?? true;
    _showSwitchAccountBarButton =
        _prefs!.getBool(_kShowSwitchAccountBarButton) ?? true;
    _showExportEntry = _prefs!.getBool(_kShowExportEntry) ?? true;
    notifyListeners();
  }

  Future<void> _set(
    String key,
    bool value,
    void Function() assign,
  ) async {
    assign();
    notifyListeners();
    await _prefs?.setBool(key, value);
  }

  Future<void> setShowAccountCard(bool value) => _set(
        _kShowAccountCard,
        value,
        () => _showAccountCard = value,
      );

  Future<void> setShowPhone(bool value) => _set(
        _kShowPhone,
        value,
        () => _showPhone = value,
      );

  Future<void> setShowContactsEntry(bool value) => _set(
        _kShowContactsEntry,
        value,
        () => _showContactsEntry = value,
      );

  Future<void> setShowProxyBarButton(bool value) => _set(
        _kShowProxyBarButton,
        value,
        () => _showProxyBarButton = value,
      );

  Future<void> setShowSwitchAccountBarButton(bool value) => _set(
        _kShowSwitchAccountBarButton,
        value,
        () => _showSwitchAccountBarButton = value,
      );

  Future<void> setShowExportEntry(bool value) => _set(
        _kShowExportEntry,
        value,
        () => _showExportEntry = value,
      );
}
