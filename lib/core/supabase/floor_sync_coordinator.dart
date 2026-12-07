import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/database_bloat_maintenance.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/supabase/tenant_local_guard.dart';
import 'package:manufex/core/sync/sync_health.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/billing/data/subscription_entitlement_service.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_sync.dart';

/// Starts cloud sync only after a floor employee is authenticated with a JWT.
class FloorSyncCoordinator {
  FloorSyncCoordinator({
    required AuthBloc auth,
    required SupabaseCrudSync crud,
    required WarehouseReceiptSync receipts,
    required DatabaseBloatMaintenance bloat,
    required TenantContext tenant,
    required TenantLocalGuard localGuard,
    SyncHealthStore? health,
    SubscriptionEntitlementService? entitlement,
  }) : _auth = auth,
       _crud = crud,
       _receipts = receipts,
       _bloat = bloat,
       _tenant = tenant,
       _localGuard = localGuard,
       _health = health,
       _entitlement = entitlement;

  final AuthBloc _auth;
  final SupabaseCrudSync _crud;
  final WarehouseReceiptSync _receipts;
  final DatabaseBloatMaintenance _bloat;
  final TenantContext _tenant;
  final TenantLocalGuard _localGuard;
  final SyncHealthStore? _health;
  final SubscriptionEntitlementService? _entitlement;

  StreamSubscription<AuthState>? _subscription;
  var _started = false;
  Future<void>? _authWork;

  void start() {
    _subscription ??= _auth.stream.listen(_onAuth);
    _onAuth(_auth.state);
  }

  void _onAuth(AuthState state) {
    _authWork = _handleAuth(state);
  }

  Future<void> _handleAuth(AuthState state) async {
    if (state is AuthAuthenticated) {
      _tenant.clear();
      try {
        final accountId = await _tenant.accountId(forceRefresh: true);
        if (accountId != null) {
          final wiped = await _localGuard.bindAccount(accountId);
          if (wiped) {
            _health?.clearAll();
            debugPrint(
              'TenantLocalGuard wiped Hive for new account $accountId',
            );
          }
          // Phase A: read-only entitlement refresh. Fail-open; never blocks sync.
          unawaited(
            _entitlement?.refresh(accountId).catchError((Object error, _) {
              debugPrint('Entitlement refresh skipped: $error');
              return null;
            }),
          );
        }
      } catch (error, stackTrace) {
        debugPrint('Tenant bind failed: $error\n$stackTrace');
      }
      if (_started) {
        unawaited(syncNow());
        return;
      }
      _started = true;
      unawaited(_crud.start());
      unawaited(_receipts.start());
      _bloat.start();
      return;
    }
    if (state is AuthUnauthenticated || state is AuthFailureState) {
      _tenant.clear();
      final wasStarted = _started;
      _started = false;
      // Best-effort final sync so pending local changes are not lost on logout.
      if (wasStarted) {
        try {
          await syncNow().timeout(const Duration(seconds: 15));
        } catch (error, stackTrace) {
          debugPrint('Final sync before logout failed: $error\n$stackTrace');
        }
      }
      _health?.clearAll();
      // Skip wipe on cold start before any tenant was bound.
      if (_localGuard.lastAccountId == null) return;
      try {
        await _localGuard.clearBoundAccount();
      } catch (error, stackTrace) {
        debugPrint('Tenant local clear failed: $error\n$stackTrace');
      }
    }
  }

  /// Manually triggers all sync loops. Useful for retry from UI.
  Future<void> syncNow() async {
    await Future.wait([_crud.sync(), _receipts.sync()]);
  }

  /// Exposed for tests that need to await the latest auth side effects.
  Future<void> get pendingAuthWork async {
    await _authWork;
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
