import 'package:manufex/app/router/routes.dart';

enum UserRole {
  operator,
  waterSpider,
  warehouseStaff,
  qualityControl,
  admin,
  inventory,
  sales,
  ppic;

  String get storageValue => switch (this) {
    UserRole.operator => 'operator',
    UserRole.waterSpider => 'water_spider',
    UserRole.warehouseStaff => 'warehouse_staff',
    UserRole.qualityControl => 'quality_control',
    UserRole.admin => 'admin',
    UserRole.inventory => 'inventory',
    UserRole.sales => 'sales',
    UserRole.ppic => 'ppic',
  };

  /// Post-login landing for every floor role.
  String get homePath => AppRoutes.dashboard;

  /// Role workspace opened from the tracking dashboard CTA.
  String get workspacePath => switch (this) {
    UserRole.operator => AppRoutes.production,
    UserRole.waterSpider => AppRoutes.production,
    UserRole.warehouseStaff => AppRoutes.warehouse,
    UserRole.qualityControl => AppRoutes.quality,
    UserRole.admin => AppRoutes.catalog,
    UserRole.inventory => AppRoutes.inventory,
    UserRole.sales => AppRoutes.sales,
    UserRole.ppic => AppRoutes.ppic,
  };

  String get displayLabel => switch (this) {
    UserRole.operator => 'Production operator',
    UserRole.waterSpider => 'Water spider',
    UserRole.warehouseStaff => 'Warehouse staff',
    UserRole.qualityControl => 'Quality control',
    UserRole.admin => 'Admin',
    UserRole.inventory => 'Inventory',
    UserRole.sales => 'Sales',
    UserRole.ppic => 'PPIC',
  };

  static UserRole? fromStorage(String? value) {
    return switch (value) {
      'operator' => UserRole.operator,
      'water_spider' => UserRole.waterSpider,
      'warehouse_staff' => UserRole.warehouseStaff,
      'quality_control' => UserRole.qualityControl,
      'admin' => UserRole.admin,
      'inventory' => UserRole.inventory,
      'sales' => UserRole.sales,
      'ppic' => UserRole.ppic,
      _ => null,
    };
  }
}
