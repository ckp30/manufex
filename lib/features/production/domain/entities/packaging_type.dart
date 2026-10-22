import 'package:equatable/equatable.dart';

class PackagingType extends Equatable {
  const PackagingType({
    required this.id,
    required this.code,
    required this.name,
    required this.maxCapacity,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final int maxCapacity;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    code,
    name,
    maxCapacity,
    createdAt,
    updatedAt,
  ];
}
