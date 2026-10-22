import 'package:equatable/equatable.dart';

/// One day of one product on the admin report.
class ProductReportLine extends Equatable {
  const ProductReportLine({
    required this.date,
    required this.productName,
    required this.quantity,
    required this.completed,
    required this.rejected,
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

  /// Selesai plus reject.
  int get overall => completed + rejected;

  @override
  List<Object?> get props => [date, productName, quantity, completed, rejected];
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
