import 'package:manufex/features/bom/domain/bom_models.dart';
import 'package:manufex/features/bom/domain/scaled_quantity.dart';

/// Units shared by food, beverage, automotive, textile, garment,
/// footwear, furniture, and electronics recipes.
///
/// Each factor is the size of one unit in the dimension base:
/// piece, kilogram, liter, meter, or square meter.
abstract final class StandardUnits {
  static final all = <UnitOfMeasure>[
    _count('pcs', 'PCS', 'Pieces', 'Pcs', '1'),
    _count('pair', 'PASANG', 'Pair', 'Pasang', '2'),
    _count('dozen', 'LUSIN', 'Dozen', 'Lusin', '12'),
    _mass('mg', 'MG', 'Milligram', 'Miligram', '0.000001'),
    _mass('g', 'G', 'Gram', 'Gram', '0.001'),
    _mass('kg', 'KG', 'Kilogram', 'Kilogram', '1'),
    _mass('t', 'TON', 'Tonne', 'Ton', '1000'),
    _mass('oz', 'OZ', 'Ounce', 'Ons', '0.028349523'),
    _mass('lb', 'LB', 'Pound', 'Pon', '0.453592370'),
    _volume('ml', 'ML', 'Milliliter', 'Mililiter', '0.001'),
    _volume('cl', 'CL', 'Centiliter', 'Sentiliter', '0.01'),
    _volume('l', 'L', 'Liter', 'Liter', '1'),
    _volume('m3', 'M3', 'Cubic meter', 'Meter kubik', '1000'),
    _volume(
      'floz',
      'FL OZ',
      'Fluid ounce (US)',
      'Ons cair (US)',
      '0.029573530',
    ),
    _volume('gal', 'GAL', 'Gallon (US)', 'Galon (US)', '3.785411784'),
    _length('mm', 'MM', 'Millimeter', 'Milimeter', '0.001'),
    _length('cm', 'CM', 'Centimeter', 'Sentimeter', '0.01'),
    _length('m', 'M', 'Meter', 'Meter', '1'),
    _length('km', 'KM', 'Kilometer', 'Kilometer', '1000'),
    _length('in', 'IN', 'Inch', 'Inci', '0.0254'),
    _length('ft', 'FT', 'Foot', 'Kaki', '0.3048'),
    _length('yd', 'YD', 'Yard', 'Yard', '0.9144'),
    _area('cm2', 'CM2', 'Square centimeter', 'Sentimeter persegi', '0.0001'),
    _area('m2', 'M2', 'Square meter', 'Meter persegi', '1'),
    _area('ft2', 'FT2', 'Square foot', 'Kaki persegi', '0.092903040'),
  ];

  static UnitOfMeasure _count(
    String id,
    String code,
    String nameEn,
    String nameId,
    String factor,
  ) {
    return _unit(id, code, nameEn, nameId, MeasureDimension.count, factor);
  }

  static UnitOfMeasure _mass(
    String id,
    String code,
    String nameEn,
    String nameId,
    String factor,
  ) {
    return _unit(id, code, nameEn, nameId, MeasureDimension.mass, factor);
  }

  static UnitOfMeasure _volume(
    String id,
    String code,
    String nameEn,
    String nameId,
    String factor,
  ) {
    return _unit(id, code, nameEn, nameId, MeasureDimension.volume, factor);
  }

  static UnitOfMeasure _length(
    String id,
    String code,
    String nameEn,
    String nameId,
    String factor,
  ) {
    return _unit(id, code, nameEn, nameId, MeasureDimension.length, factor);
  }

  static UnitOfMeasure _area(
    String id,
    String code,
    String nameEn,
    String nameId,
    String factor,
  ) {
    return _unit(id, code, nameEn, nameId, MeasureDimension.area, factor);
  }

  static UnitOfMeasure _unit(
    String id,
    String code,
    String nameEn,
    String nameId,
    MeasureDimension dimension,
    String factor,
  ) {
    final parsed = ScaledQuantity.tryParse(factor);
    if (parsed == null || !parsed.isPositive) {
      throw StateError('Standard unit $id has no factor.');
    }
    return UnitOfMeasure(
      id: id,
      code: code,
      nameId: nameId,
      nameEn: nameEn,
      dimension: dimension,
      factorToBase: parsed,
      systemDefined: true,
    );
  }
}
