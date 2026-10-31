import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/supabase/database_bloat_maintenance.dart';
import 'package:manufex/core/supabase/local_first_sync.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/core/supabase/tenant_context.dart';
import 'package:manufex/core/supabase/tenant_local_guard.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_receipt_sync.dart';

/// Starts cloud sync only after a floor employee is authenticated with a JWT.
class FloorSyncCoordinator {
  FloorSyncCoordinator({
    required AuthBloc auth,
    required SupabaseCrudSync crud,
    required LocalFirstSync localFirst,
    required WarehouseReceiptSync receipts,
    required DatabaseBloatMaintenance bloat,
    required TenantContext tenant,
    required TenantLocalGuard localGuard,
  }) : _auth = auth,
       _crud = crud,
       _localFirst = localFirst,
       _receipts = receipts,
       _bloat = bloat,
       _tenant = tenant,
       _localGuard = localGuard;

  final AuthBloc _auth;
  final SupabaseCrudSync _crud;
  final LocalFirstSync _localFirst;
  final WarehouseReceiptSync _receipts;
  final DatabaseBloatMaintenance _bloat;
  final TenantContext _tenant;
  final TenantLocalGuard _localGuard;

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
            debugPrint('TenantLocalGuard wiped Hive for new account $accountId');
          }
        }
      } catch (error, stackTrace) {
        debugPrint('Tenant bind failed: $error\n$stackTrace');
      }
      if (_started) {
        unawaited(_crud.sync());
        unawaited(_localFirst.sync());
        unawaited(_receipts.sync());
        return;
      }
      _started = true;
      unawaited(_crud.start());
      unawaited(_localFirst.start());
      unawaited(_receipts.start());
      _bloat.start();
      return;
    }
    if (state is AuthUnauthenticated || state is AuthFailureState) {
      _tenant.clear();
      _started = false;
      // Skip wipe on cold start before any tenant was bound.
      if (_localGuard.lastAccountId == null) return;
      try {
        await _localGuard.clearBoundAccount();
      } catch (error, stackTrace) {
        debugPrint('Tenant local clear failed: $error\n$stackTrace');
      }
    }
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
