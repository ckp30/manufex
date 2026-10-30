import 'package:manufex/app/router/routes.dart';

enum UserRole {
  operator,
  warehouseStaff,
  qualityControl,
  admin,
  inventory;

  String get storageValue => switch (this) {
    UserRole.operator => 'operator',
    UserRole.warehouseStaff => 'warehouse_staff',
    UserRole.qualityControl => 'quality_control',
    UserRole.admin => 'admin',
    UserRole.inventory => 'inventory',
  };

  /// Post-login landing for every floor role.
  String get homePath => AppRoutes.dashboard;

  /// Role workspace opened from the tracking dashboard CTA.
  String get workspacePath => switch (this) {
    UserRole.operator => AppRoutes.production,
    UserRole.warehouseStaff => AppRoutes.warehouse,
    UserRole.qualityControl => AppRoutes.quality,
    UserRole.admin => AppRoutes.catalog,
    UserRole.inventory => AppRoutes.inventory,
  };

  String get displayLabel => switch (this) {
    UserRole.operator => 'Production operator',
    UserRole.warehouseStaff => 'Warehouse staff',
    UserRole.qualityControl => 'Quality control',
    UserRole.admin => 'Admin',
    UserRole.inventory => 'Inventory',
  };

  static UserRole? fromStorage(String? value) {
    return switch (value) {
      'operator' => UserRole.operator,
      'warehouse_staff' => UserRole.warehouseStaff,
      'quality_control' => UserRole.qualityControl,
      'admin' => UserRole.admin,
      'inventory' => UserRole.inventory,
      _ => null,
    };
  }
}
