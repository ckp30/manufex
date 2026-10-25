import 'dart:convert';

import 'package:manufex/features/production/domain/entities/label_template.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The label layout shared by admin edits and the production printer.
class LabelTemplateStore {
  LabelTemplateStore(this._preferences);

  final SharedPreferences _preferences;

  static const storageKey = 'label_template';

  LabelTemplate read() {
    final raw = _preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return LabelTemplate.standard;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return LabelTemplate.standard;
      return LabelTemplate.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      return LabelTemplate.standard;
    }
  }

  Future<void> save(LabelTemplate template) {
    final stamped = template.copyWith(updatedAt: DateTime.now().toUtc());
    return _preferences.setString(storageKey, jsonEncode(stamped.toJson()));
  }

  /// Writes a template pulled from the server without marking it as a new edit.
  Future<void> replace(LabelTemplate template) {
    return _preferences.setString(storageKey, jsonEncode(template.toJson()));
  }
}
