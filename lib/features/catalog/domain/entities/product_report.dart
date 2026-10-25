import 'package:equatable/equatable.dart';

/// One day of one product on the admin report.
class ProductReportLine extends Equatable {
  const ProductReportLine({
    required this.date,
    required this.productName,
    required this.quantity,
    required this.completed,
    required this.rejected,
    this.boxNumbers = const [],
  });

  /// Local calendar day, without a time of day.
  final DateTime date;
  final String productName;

  /// Units scanned into boxes that day.
  final int quantity;

  /// Units with status selesai.
  final int completed;

  /// Units short at warehouse receipt.
  final int rejected;

  /// Boxes that contributed units to this product on this day.
  final List<String> boxNumbers;

  /// Selesai plus reject.
  int get overall => completed + rejected;

  @override
  List<Object?> get props => [
    date,
    productName,
    quantity,
    completed,
    rejected,
    boxNumbers,
  ];
}

/// One filled box and the products inside it.
class BoxContentEntry extends Equatable {
  const BoxContentEntry({
    required this.boxNumber,
    required this.productName,
    required this.quantity,
    required this.at,
    this.contents = const [],
  });

  final String boxNumber;

  /// Product name, or Campuran when the box holds more than one product.
  final String productName;
  final int quantity;
  final DateTime at;

  /// One line per product inside a mix box. Empty for a single-product box.
  final List<String> contents;

  @override
  List<Object?> get props => [boxNumber, productName, quantity, at, contents];
}

class ProductReport extends Equatable {
  const ProductReport(this.lines);

  final List<ProductReportLine> lines;

  int get quantity => lines.fold(0, (sum, line) => sum + line.quantity);

  int get completed => lines.fold(0, (sum, line) => sum + line.completed);

  int get rejected => lines.fold(0, (sum, line) => sum + line.rejected);

  int get overall => completed + rejected;

  @override
  List<Object?> get props => [lines];
}
