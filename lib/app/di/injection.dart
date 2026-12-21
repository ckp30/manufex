import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/locale/app_language.dart';
import 'package:manufex/app/router/app_router.dart';
import 'package:manufex/core/database/hive_service.dart';
import 'package:manufex/core/database/local/local_hive_service.dart';
import 'package:manufex/core/network/connectivity_service.dart';
import 'package:manufex/core/privacy/device_data_eraser.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/core/printer/printer_service.dart';
import 'package:manufex/core/storage/secure_token_store.dart';
import 'package:manufex/core/storage/session_cache.dart';
import 'package:manufex/core/supabase/database_bloat_maintenance.dart';
import 'package:manufex/core/supabase/floor_sync_coordinator.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/supabase/remote_table_api.dart';
import 'package:manufex/core/supabase/supabase_gateway.dart';
import 'package:manufex/core/supabase/sync_cursor_store.dart';
import 'package:manufex/core/supabase/sync_gate.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/supabase/tenant_local_guard.dart';
import 'package:manufex/core/sync/sync_health.dart';
import 'package:manufex/core/update/app_update_service.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_cache.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_remote.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_service.dart';
import 'package:manufex/core/sop/audit_log_service.dart';
import 'package:manufex/core/sop/sop_json_store.dart';
import 'package:manufex/features/dashboard/data/production_tracking_realtime.dart';
import 'package:manufex/features/dashboard/data/production_tracking_remote.dart';
import 'package:manufex/features/bom/data/datasources/bom_local_services.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/bom/data/services/company_field_store.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/services/catalog_service.dart';
import 'package:manufex/features/catalog/data/services/product_report_service.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/catalog/data/services/qc_inspection_service.dart';
import 'package:manufex/features/catalog/data/services/qc_repack_service.dart';
import 'package:manufex/features/catalog/data/services/reject_claim_service.dart';
import 'package:manufex/features/catalog/data/services/reject_scan_service.dart';
import 'package:manufex/features/ppic/data/ppic_service.dart';
import 'package:manufex/features/production/data/services/floor_events_service.dart';
import 'package:manufex/features/sales/data/sales_order_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_logistics_service.dart';
import 'package:manufex/features/auth/data/datasources/auth_local_ds.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/production/data/datasources/packaging_type_local_service.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/production/data/services/label_template_store.dart';
import 'package:manufex/features/production/data/services/work_order_admin_service.dart';
import 'package:manufex/features/production/data/services/production_floor_service.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_invoice_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_return_local_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_api.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_sync.dart';
import 'package:manufex/features/auth/data/datasources/auth_mock_ds.dart';
import 'package:manufex/features/auth/data/datasources/auth_remote_ds.dart';
import 'package:manufex/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';
import 'package:manufex/features/auth/domain/usecases/login.dart';
import 'package:manufex/features/auth/domain/usecases/logout.dart';
import 'package:manufex/features/auth/domain/usecases/restore_session.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  sl.registerSingleton(AppLanguage(prefs));
  sl.registerSingleton(CompanyFieldStore(preferences: prefs));
  sl.registerLazySingleton(() => SopJsonStore(sl()));
  sl.registerLazySingleton(() => AuditLogService(sl()));
  sl.registerLazySingleton(() => SalesOrderService(sl(), sl()));
  sl.registerLazySingleton(
    () => const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  );

  sl.registerLazySingleton(() => SecureTokenStore(sl()));
  sl.registerLazySingleton(() => SessionCache(sl()));
  sl.registerLazySingleton(
    () => DeviceDataEraser(
      hive: sl(),
      tokenStore: sl(),
      sessionCache: sl(),
      preferences: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => TenantLocalGuard(
      wipeCache: () => sl<DeviceDataEraser>().clearCache(),
      preferences: sl(),
    ),
  );
  sl.registerLazySingleton(LocalHiveService.new);
  sl.registerLazySingleton(() => HiveService(local: sl()));
  sl.registerLazySingleton(WorkOrderLocalService.new);
  sl.registerLazySingleton(PackagingTypeLocalService.new);
  sl.registerLazySingleton(ProductionBoxLocalService.new);
  sl.registerLazySingleton(WarehouseInboundLocalService.new);
  sl.registerLazySingleton(WarehouseInvoiceLocalService.new);
  sl.registerLazySingleton(WarehouseReturnLocalService.new);
  sl.registerLazySingleton(RejectScanLocalService.new);
  sl.registerLazySingleton(CatalogProductLocalService.new);
  sl.registerLazySingleton(UnitLocalService.new);
  sl.registerLazySingleton(ItemLocalService.new);
  sl.registerLazySingleton(BomLocalService.new);
  sl.registerLazySingleton(() => CatalogService(sl(), sync: sl()));
  sl.registerLazySingleton(ConnectivityService.new);
  sl.registerLazySingleton(() => AppUpdateService(preferences: sl()));
  sl.registerLazySingleton(SupabaseGateway.new);
  sl.registerLazySingleton(
    () => TenantContext(
      hasSession: () {
        final gateway = sl<SupabaseGateway>();
        if (!gateway.isReady) return false;
        return gateway.client.auth.currentSession != null;
      },
      resolveAccountId: () async {
        final gateway = sl<SupabaseGateway>();
        if (!gateway.isReady) return null;
        final raw = await gateway.client.rpc('current_subscription_account_id');
        if (raw is String && raw.trim().isNotEmpty) return raw.trim();
        if (raw == null) return null;
        final text = '$raw'.trim();
        return text.isEmpty ? null : text;
      },
    ),
  );
  sl.registerLazySingleton<SyncCursorStore>(
    () => PreferencesSyncCursorStore(sl()),
  );
  sl.registerLazySingleton<RemoteTableApi>(() => SupabaseRemoteApi(sl()));
  sl.registerLazySingleton(SyncGate.new);
  sl.registerLazySingleton(SyncHealthStore.new);
  sl.registerLazySingleton(
    () => SupabaseCrudSync(
      remote: sl(),
      workOrders: sl(),
      packagingTypes: sl(),
      boxes: sl(),
      products: sl(),
      inbounds: sl(),
      scans: sl(),
      units: sl(),
      items: sl(),
      boms: sl(),
      preferences: sl(),
      isReady: () => sl<SupabaseGateway>().isReady,
      isOnline: () => sl<ConnectivityService>().isOnline,
      tenant: sl(),
      onOnline: sl<ConnectivityService>().onStatusChanged,
      gate: sl(),
      health: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => BomDirectory(units: sl(), items: sl(), boms: sl(), sync: sl()),
  );
  sl.registerLazySingleton(
    () => DatabaseBloatMaintenance(
      rpc: () =>
          sl<SupabaseGateway>().client.rpc(DatabaseBloatMaintenance.rpcName),
      // RPC is granted to authenticated only; mock/local sessions skip it.
      isReady: () {
        final gateway = sl<SupabaseGateway>();
        return gateway.isReady && gateway.client.auth.currentSession != null;
      },
      isOnline: () => sl<ConnectivityService>().isOnline,
      onOnline: sl<ConnectivityService>().onStatusChanged,
      lastCheckedAt: () {
        final raw = sl<SharedPreferences>().getString(
          'database_bloat_checked_at',
        );
        if (raw == null) return null;
        return DateTime.tryParse(raw);
      },
      rememberCheckedAt: (checkedAt) async {
        await sl<SharedPreferences>().setString(
          'database_bloat_checked_at',
          checkedAt.toUtc().toIso8601String(),
        );
      },
    ),
  );
  sl.registerLazySingleton<WarehouseReceiptApi>(HttpWarehouseReceiptApi.new);
  sl.registerLazySingleton(
    () => WarehouseReceiptService(
      boxes: sl(),
      workOrders: sl(),
      inbounds: sl(),
      onChanged: () => sl<WarehouseReceiptSync>().sync(),
    ),
  );
  sl.registerLazySingleton(
    () => WarehouseStockService(receipts: sl(), invoices: sl(), returns: sl()),
  );
  sl.registerLazySingleton(
    () => WarehouseLogisticsService(
      store: sl(),
      boxes: sl(),
      stock: sl(),
      invoices: sl(),
      salesOrders: sl(),
      audit: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => FloorEventsService(
      store: sl(),
      workOrders: sl(),
      audit: sl(),
      bomDirectory: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => QcInspectionService(store: sl(), boxes: sl(), audit: sl()),
  );
  sl.registerLazySingleton(
    () => QcRepackService(store: sl(), boxes: sl(), audit: sl()),
  );
  sl.registerLazySingleton(
    () => PpicService(
      store: sl(),
      bomDirectory: sl(),
      workOrders: sl(),
      salesOrders: sl(),
      audit: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => WarehouseReceiptSync(
      api: sl(),
      remote: sl(),
      boxes: sl(),
      workOrders: sl(),
      packagingTypes: sl(),
      inbounds: sl(),
      isReady: () => sl<SupabaseGateway>().isReady,
      isOnline: () => sl<ConnectivityService>().isOnline,
      tenant: sl(),
      onOnline: sl<ConnectivityService>().onStatusChanged,
      gate: sl(),
      health: sl(),
    ),
  );
  sl.registerLazySingleton(PrinterService.new);
  sl.registerLazySingleton(
    () => ProductionFloorService(
      workOrders: sl(),
      packagingTypes: sl(),
      boxes: sl(),
      sync: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => ProductionTrackingRemote(() => sl<SupabaseGateway>().client),
  );
  sl.registerLazySingleton(
    () => ProductionTrackingRealtime(() => sl<SupabaseGateway>().client),
    dispose: (service) => service.dispose(),
  );
  sl.registerLazySingleton(
    () => ProductionTrackingService(
      workOrders: sl(),
      boxes: sl(),
      rejectScans: sl(),
      inbounds: sl(),
      tenant: sl(),
      fetchRemote: (accountId) =>
          sl<ProductionTrackingRemote>().fetch(accountId),
      isOnline: () => sl<ConnectivityService>().isOnline,
    ),
  );
  sl.registerLazySingleton(
    () => WorkOrderAdminService(sl(), boxes: sl(), sync: sl()),
  );
  sl.registerLazySingleton(
    () => ProductReportService(
      workOrders: sl(),
      boxes: sl(),
      inbounds: sl(),
      scans: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => RejectScanService(
      workOrders: sl(),
      scans: sl(),
      onChanged: () => sl<SupabaseCrudSync>().sync(),
    ),
  );
  sl.registerLazySingleton(
    () => RejectClaimService(
      inbounds: sl(),
      onChanged: () => sl<WarehouseReceiptSync>().sync(),
    ),
  );
  sl.registerLazySingleton(() => LabelTemplateStore(sl()));
  sl.registerLazySingleton<BoxLabelPrinter>(
    () => BluetoothLabelPrinter(printer: sl(), templates: sl()),
  );
  sl.registerLazySingleton(() => ProductionBloc(floor: sl(), printer: sl()));

  sl.registerLazySingleton(AuthMockDataSource.new);
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => SupabaseAuthRemoteDataSource(sl()),
  );
  sl.registerLazySingleton(
    () => AuthLocalDataSource(tokenStore: sl(), sessionCache: sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      mockDataSource: sl(),
      localDataSource: sl(),
      // Debug builds accept demo NIKs locally. Release needs an explicit
      // dart-define so production never falls back to mock accounts.
      allowMockFallback:
          const bool.fromEnvironment(
            'MANUFEX_ALLOW_MOCK_AUTH',
            defaultValue: false,
          ) ||
          !const bool.fromEnvironment('dart.vm.product'),
    ),
  );

  sl.registerLazySingleton(() => Login(sl()));
  sl.registerLazySingleton(() => Logout(sl()));
  sl.registerLazySingleton(() => RestoreSession(sl()));

  sl.registerLazySingleton(
    () => AuthBloc(login: sl(), logout: sl(), restoreSession: sl()),
  );
  sl.registerLazySingleton(
    () => SubscriptionEntitlementService(
      remote: SubscriptionEntitlementRemote(() => sl<SupabaseGateway>().client),
      cache: SubscriptionEntitlementCache(sl()),
    ),
  );
  sl.registerLazySingleton(
    () => FloorSyncCoordinator(
      auth: sl(),
      crud: sl(),
      receipts: sl(),
      bloat: sl(),
      tenant: sl(),
      localGuard: sl(),
      health: sl(),
      entitlement: sl(),
    ),
  );
  sl.registerLazySingleton<GoRouter>(
    () => createAppRouter(
      authBloc: sl(),
      productionBloc: sl(),
      labelPrinter: sl(),
    ),
  );
}
