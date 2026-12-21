/// Exact decimal with 9 fractional digits.
///
/// Manufacturing quantities stay in integers so scrap and unit conversion
/// cannot drift the way binary floating point does. Inputs with more than
/// 9 decimal places are rejected instead of being rounded quietly.
class ScaledQuantity implements Comparable<ScaledQuantity> {
  const ScaledQuantity._(this.units);

  const ScaledQuantity.fromUnits(this.units);

  /// 10^9. One unit is one nano-step of the displayed number.
  static const scale = 1000000000;

  static const zero = ScaledQuantity._(0);
  static const one = ScaledQuantity._(scale);
  static const hundred = ScaledQuantity._(100 * scale);

  final int units;

  bool get isNegative => units < 0;
  bool get isPositive => units > 0;
  bool get isZero => units == 0;

  static ScaledQuantity? tryParse(String input) {
    var text = input.trim().replaceAll(' ', '');
    if (text.isEmpty) return null;
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    } else if (text.startsWith('+')) {
      text = text.substring(1);
    }
    if (text.isEmpty) return null;

    if (text.contains(',') && text.contains('.')) {
      final comma = text.lastIndexOf(',');
      final dot = text.lastIndexOf('.');
      if (comma > dot) {
        text = text.replaceAll('.', '').replaceAll(',', '.');
      } else {
        text = text.replaceAll(',', '');
      }
    } else if (text.contains(',')) {
      text = text.replaceAll(',', '.');
    }

    final parts = text.split('.');
    if (parts.length > 2 || parts[0].isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(parts[0])) return null;
    final fraction = parts.length == 2 ? parts[1] : '';
    if (fraction.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fraction)) {
      return null;
    }
    if (fraction.length > 9) return null;

    final whole = BigInt.parse(parts[0]);
    final frac = fraction.isEmpty
        ? BigInt.zero
        : BigInt.parse(fraction.padRight(9, '0'));
    var combined = whole * BigInt.from(scale) + frac;
    if (negative) combined = -combined;
    final fitted = _tryFit(combined);
    if (fitted == null) return null;
    return ScaledQuantity._(fitted);
  }

  ScaledQuantity operator +(ScaledQuantity other) {
    return ScaledQuantity._(
      _fit(BigInt.from(units) + BigInt.from(other.units)),
    );
  }

  ScaledQuantity operator -(ScaledQuantity other) {
    return ScaledQuantity._(
      _fit(BigInt.from(units) - BigInt.from(other.units)),
    );
  }

  ScaledQuantity operator *(ScaledQuantity other) {
    final product = BigInt.from(units) * BigInt.from(other.units);
    return ScaledQuantity._(_divRound(product, BigInt.from(scale)));
  }

  ScaledQuantity operator /(ScaledQuantity other) {
    if (other.units == 0) throw const QuantityOverflow();
    final numerator = BigInt.from(units) * BigInt.from(scale);
    return ScaledQuantity._(_divRound(numerator, BigInt.from(other.units)));
  }

  /// Gross requirement. [scrapPercent] is `5` for 5%, not a fraction.
  ScaledQuantity withScrap(ScaledQuantity scrapPercent) {
    return (this * (hundred + scrapPercent)) / hundred;
  }

  /// Converts [this] from [fromFactor] into [toFactor].
  ///
  /// Both factors are the size of one source unit in the dimension base.
  ScaledQuantity convert({
    required ScaledQuantity fromFactor,
    required ScaledQuantity toFactor,
  }) {
    if (!fromFactor.isPositive || !toFactor.isPositive) {
      throw const QuantityOverflow();
    }
    return (this * fromFactor) / toFactor;
  }

  String format({bool decimalComma = false}) {
    final negative = units < 0;
    final absolute = units.abs();
    final whole = absolute ~/ scale;
    var fraction = (absolute % scale).toString().padLeft(9, '0');
    while (fraction.endsWith('0') && fraction.isNotEmpty) {
      fraction = fraction.substring(0, fraction.length - 1);
    }
    final body = fraction.isEmpty ? '$whole' : '$whole.$fraction';
    final shown = decimalComma ? body.replaceAll('.', ',') : body;
    return negative ? '-$shown' : shown;
  }

  @override
  int compareTo(ScaledQuantity other) => units.compareTo(other.units);

  @override
  bool operator ==(Object other) =>
      other is ScaledQuantity && other.units == units;

  @override
  int get hashCode => units.hashCode;

  @override
  String toString() => format();

  static int _fit(BigInt value) {
    final fitted = _tryFit(value);
    if (fitted == null) throw const QuantityOverflow();
    return fitted;
  }

  static int? _tryFit(BigInt value) {
    if (value.bitLength > 63) return null;
    final asInt = value.toInt();
    if (BigInt.from(asInt) != value) return null;
    return asInt;
  }

  static int _divRound(BigInt numerator, BigInt denominator) {
    if (denominator == BigInt.zero) throw const QuantityOverflow();
    final negative = numerator.isNegative ^ denominator.isNegative;
    final dividend = numerator.abs();
    final divisor = denominator.abs();
    var quotient = dividend ~/ divisor;
    final remainder = dividend % divisor;
    if (remainder * BigInt.two >= divisor) quotient += BigInt.one;
    return _fit(negative ? -quotient : quotient);
  }
}

class QuantityOverflow implements Exception {
  const QuantityOverflow();
}
