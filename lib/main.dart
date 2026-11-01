import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:manufex/app/di/injection.dart';
import 'package:manufex/app/launch/launch_gate.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/core/constants/app_constants.dart';
import 'package:manufex/core/database/hive_service.dart';
import 'package:manufex/core/supabase/floor_sync_coordinator.dart';
import 'package:manufex/core/supabase/supabase_gateway.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/auth/presentation/pages/mobile_only_page.dart';
import 'package:manufex/features/bom/data/services/bom_directory.dart';
import 'package:manufex/features/catalog/data/services/catalog_seed.dart';
import 'package:manufex/features/production/data/services/production_floor_seed.dart';
import 'package:manufex/features/sop/data/sop_trial_seed.dart';
import 'package:manufex/subscription/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    await runSubscriptionPortal();
    return;
  }
  if (!isMobilePhonePlatform()) {
    runApp(const MobileOnlyApp());
    return;
  }
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(LaunchGate(bootstrap: bootstrapManufex));
}

Future<void> bootstrapManufex() async {
  await configureDependencies();
  await sl<HiveService>().init();
  await sl<BomDirectory>().ensureStandardUnits();
  await sl<SupabaseGateway>().init();
  // Seeds stay local-only until the first authenticated tenant sync.
  final suppressDemoSeed =
      sl<SharedPreferences>().getBool(AppConstants.suppressDemoSeedKey) ??
      false;
  if (!suppressDemoSeed) {
    await sl<ProductionFloorSeed>().applyIfEmpty();
    await sl<CatalogSeed>().applyIfEmpty();
    await sl<SopTrialSeed>().applyIfEmpty();
  }
  final auth = sl<AuthBloc>();
  // Listen before AuthStarted so the restored session can kick off sync.
  sl<FloorSyncCoordinator>().start();
  auth.add(const AuthStarted());
}
