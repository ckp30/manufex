import 'package:equatable/equatable.dart';

class CatalogProduct extends Equatable {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.barcode,
    required this.isRegistered,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String barcode;
  final bool isRegistered;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    name,
    barcode,
    isRegistered,
    createdAt,
    updatedAt,
  ];
}

abstract final class CatalogMessages {
  static const unregistered = 'Barang tidak terdaftar';
}
