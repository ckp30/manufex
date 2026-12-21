import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/core/error/failures.dart';
import 'package:manufex/core/utils/typedefs.dart';
import 'package:manufex/features/auth/domain/entities/user.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/features/auth/domain/repositories/auth_repository.dart';
import 'package:manufex/features/auth/domain/usecases/login.dart';
import 'package:manufex/features/auth/domain/usecases/logout.dart';
import 'package:manufex/features/auth/domain/usecases/restore_session.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:manufex/core/sync/sync_health.dart';
import 'package:manufex/features/catalog/data/datasources/reject_scan_local_service.dart';
import 'package:manufex/features/dashboard/data/production_tracking_service.dart';
import 'package:manufex/features/dashboard/domain/production_tracking.dart';
import 'package:manufex/features/dashboard/presentation/pages/tracking_dashboard_page.dart';
import 'package:manufex/features/production/data/datasources/production_box_local_service.dart';
import 'package:manufex/features/production/data/datasources/work_order_local_service.dart';
import 'package:manufex/features/warehouse/data/datasources/warehouse_inbound_local_service.dart';

class _EmptyTracking extends ProductionTrackingService {
  _EmptyTracking()
    : super(
        workOrders: WorkOrderLocalService(),
        boxes: ProductionBoxLocalService(),
        rejectScans: RejectScanLocalService(),
        inbounds: WarehouseInboundLocalService(),
        clock: () => DateTime.utc(2026, 10, 30, 8),
      );

  @override
  ProductionTrackingSnapshot load() {
    final now = DateTime.utc(2026, 10, 30, 8);
    return ProductionTrackingSnapshot(
      generatedAt: now,
      activeWorkOrders: 0,
      closedWorkOrders: 0,
      dailyOrderCount: 0,
      dailyTargetQuantity: 0,
      dailyProducedQuantity: 0,
      openBoxes: 0,
      inTransitBoxes: 0,
      completedBoxes: 0,
      rejectUnits: 0,
      repairWaiting: 0,
      repairing: 0,
      repairDone: 0,
      warehouseReceivedUnits: 0,
      orders: const [],
      recentBoxes: const [],
    );
  }
}

class _SeededAuth implements AuthRepository {
  _SeededAuth(this.user);

  final User user;

  @override
  ResultFuture<User> login({
    required String username,
    required String password,
  }) async {
    return Left(CacheFailure('unused'));
  }

  @override
  Future<Either<Failure, Unit>> logout() async => const Right(unit);

  @override
  ResultFuture<User?> restoreSession() async => Right(user);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows welcome, empty KPIs, and workspace CTA', (tester) async {
    final sl = GetIt.instance;
    await sl.reset();
    sl.registerSingleton(SyncHealthStore());
    addTearDown(sl.reset);

    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const user = User(
      id: 'usr_operator',
      name: 'Line Operator',
      username: 'operator',
      role: UserRole.operator,
    );
    final repo = _SeededAuth(user);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) {
          final auth = AuthBloc(
            login: Login(repo),
            logout: Logout(repo),
            restoreSession: RestoreSession(repo),
          );
          auth.add(const AuthStarted());
          return auth;
        },
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) {
            return AppStringsHost(
              strings: AppStrings.fromBool(true),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: TrackingDashboardPage(
            tracking: _EmptyTracking(),
            listenToLocalChanges: false,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Dashboard produksi'), findsOneWidget);
    expect(find.text('Halo, Line Operator'), findsOneWidget);
    expect(find.text('WO aktif'), findsOneWidget);
    expect(find.text('WO selesai'), findsOneWidget);
    expect(find.text('Box selesai'), findsOneWidget);
    expect(find.text('Belum ada work order.'), findsOneWidget);
    expect(find.text('Belum ada isi box.'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Buka lini produksi'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
