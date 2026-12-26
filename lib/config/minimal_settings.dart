//
//  minimal_settings.dart
//
//  Persisted toggles for the minimal bot client. Decides which home entries
//  and account info are shown, so the launcher can stay lean without becoming
//  bare. Backed by SharedPreferences; a ChangeNotifier so the launcher can
//  rebuild when a switch changes.
//

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MinimalSettings extends ChangeNotifier {
  MinimalSettings._();

  /// Process-wide singleton; mirrors how the other small stores in this app
  /// are kept, so the launcher and the settings page share one state.
  static final MinimalSettings shared = MinimalSettings._();

  static const _kShowAccountHeader = 'min.showAccountHeader';
  static const _kShowProxyButton = 'min.showProxyButton';
  static const _kShowSwitchAccount = 'min.showSwitchAccount';
  static const _kShowExportEntry = 'min.showExportEntry';

  SharedPreferences? _prefs;

  bool _showAccountHeader = true;
  bool _showProxyButton = true;
  bool _showSwitchAccount = true;
  bool _showExportEntry = true;

  /// Show the current account name / identity on the home card.
  bool get showAccountHeader => _showAccountHeader;

  /// Show the proxy entry button on the home page.
  bool get showProxyButton => _showProxyButton;

  /// Show the switch-account button on the home page.
  bool get showSwitchAccount => _showSwitchAccount;

  /// Show the export-session entry in the settings page.
  bool get showExportEntry => _showExportEntry;

  /// Load persisted flags. Safe to call more than once; the second call no-ops.
  Future<void> ensureLoaded() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    _showAccountHeader = _prefs!.getBool(_kShowAccountHeader) ?? true;
    _showProxyButton = _prefs!.getBool(_kShowProxyButton) ?? true;
    _showSwitchAccount = _prefs!.getBool(_kShowSwitchAccount) ?? true;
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

  Future<void> setShowAccountHeader(bool value) => _set(
        _kShowAccountHeader,
        value,
        () => _showAccountHeader = value,
      );

  Future<void> setShowProxyButton(bool value) => _set(
        _kShowProxyButton,
        value,
        () => _showProxyButton = value,
      );

  Future<void> setShowSwitchAccount(bool value) => _set(
        _kShowSwitchAccount,
        value,
        () => _showSwitchAccount = value,
      );

  Future<void> setShowExportEntry(bool value) => _set(
        _kShowExportEntry,
        value,
        () => _showExportEntry = value,
      );
}
