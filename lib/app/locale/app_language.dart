import 'package:flutter/widgets.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device language for every screen. Indonesian unless the stored value is `en`.
class AppLanguage extends ChangeNotifier {
  AppLanguage(this._preferences) : _code = _stored(_preferences);

  final SharedPreferences _preferences;
  String _code;

  String get code => _code;

  bool get indonesian => _code != 'en';

  Locale get locale => Locale(_code);

  static String _stored(SharedPreferences preferences) {
    return preferences.getString(AppConstants.languageKey) == 'en'
        ? 'en'
        : 'id';
  }

  Future<void> setCode(String code) async {
    final next = code == 'en' ? 'en' : 'id';
    if (next == _code) return;
    _code = next;
    await _preferences.setString(AppConstants.languageKey, next);
    notifyListeners();
  }

  void reload() {
    final next = _stored(_preferences);
    if (next == _code) return;
    _code = next;
    notifyListeners();
  }
}
