import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The production field of the company, shared by every formula.
class CompanyFieldStore {
  CompanyFieldStore({
    this.preferences,
    ManufacturingSector initial = ManufacturingSector.general,
  }) : _memory = initial;

  final SharedPreferences? preferences;
  ManufacturingSector _memory;

  ManufacturingSector read() {
    final stored = preferences?.getString(AppConstants.productionFieldKey);
    return ManufacturingSector.values.asNameMap()[stored] ?? _memory;
  }

  Future<void> save(ManufacturingSector sector) async {
    _memory = sector;
    await preferences?.setString(AppConstants.productionFieldKey, sector.name);
  }
}
