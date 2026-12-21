import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:manufex/app/router/go_router_refresh.dart';
import 'package:manufex/app/router/route_guards.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/core/printer/bluetooth_label_printer.dart';
import 'package:manufex/features/admin/presentation/pages/admin_page.dart';
import 'package:manufex/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:manufex/features/auth/presentation/pages/login_page.dart';
import 'package:manufex/features/auth/presentation/pages/mobile_only_page.dart';
import 'package:manufex/features/auth/presentation/pages/session_loading_page.dart';
import 'package:manufex/features/auth/presentation/pages/unauthorized_page.dart';
import 'package:manufex/features/settings/presentation/pages/settings_detail_pages.dart';
import 'package:manufex/features/settings/presentation/pages/settings_page.dart';
import 'package:manufex/features/legal/domain/legal_copy.dart';
import 'package:manufex/features/legal/presentation/pages/legal_page.dart';
import 'package:manufex/features/bom/presentation/pages/bom_editor_page.dart';
import 'package:manufex/features/bom/presentation/pages/inventory_page.dart';
import 'package:manufex/features/catalog/presentation/pages/quality_control_page.dart';
import 'package:manufex/features/catalog/presentation/pages/quality_scanner_page.dart';
import 'package:manufex/features/catalog/presentation/pages/repack_page.dart';
import 'package:manufex/features/dashboard/presentation/pages/tracking_dashboard_page.dart';
import 'package:manufex/features/ppic/presentation/pages/ppic_page.dart';
import 'package:manufex/features/production/presentation/bloc/production_bloc.dart';
import 'package:manufex/features/production/presentation/pages/product_scanner_page.dart';
import 'package:manufex/features/production/presentation/pages/production_page.dart';
import 'package:manufex/features/production/presentation/widgets/production_print_listener.dart';
import 'package:manufex/features/sales/presentation/pages/sales_page.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_manifest_page.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_outbound_page.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_page.dart';
import 'package:manufex/features/warehouse/presentation/pages/warehouse_scanner_page.dart';

GoRouter createAppRouter({
  required AuthBloc authBloc,
  required ProductionBloc productionBloc,
  required BoxLabelPrinter labelPrinter,
}) {
  return GoRouter(
    initialLocation: AppRoutes.session,
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: (context, state) {
      return redirectForAuth(
        authState: authBloc.state,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.session,
        builder: (context, state) => const SessionLoadingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const TrackingDashboardPage(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return BlocProvider.value(
            value: productionBloc,
            child: ProductionPrintListener(printer: labelPrinter, child: child),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.production,
            builder: (context, state) => const ProductionPage(),
            routes: [
              GoRoute(
                path: 'scan',
                builder: (context, state) => const ProductScannerPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.warehouse,
        builder: (context, state) => const WarehousePage(),
        routes: [
          GoRoute(
            path: 'scan',
            builder: (context, state) => const WarehouseScannerPage(),
          ),
          GoRoute(
            path: 'outbound',
            builder: (context, state) => const WarehouseOutboundPage(),
            routes: [
              GoRoute(
                path: 'scan',
                builder: (context, state) =>
                    const WarehouseScannerPage(returnCode: true),
              ),
            ],
          ),
          GoRoute(
            path: 'receipt',
            builder: (context, state) => WarehouseManifestPage(
              code: state.uri.queryParameters['code'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.inventory,
        builder: (context, state) => const InventoryPage(),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        builder: (context, state) => const AdminPage(),
        routes: [
          GoRoute(
            path: 'bom/edit',
            builder: (context, state) =>
                BomEditorPage(bomId: state.uri.queryParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.quality,
        builder: (context, state) => const QualityControlPage(),
        routes: [
          GoRoute(
            path: 'scan',
            builder: (context, state) => const QualityScannerPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.repack,
        builder: (context, state) => const RepackPage(),
      ),
      GoRoute(
        path: AppRoutes.sales,
        builder: (context, state) => const SalesPage(),
      ),
      GoRoute(
        path: AppRoutes.ppic,
        builder: (context, state) => const PpicPage(),
      ),
      GoRoute(
        path: AppRoutes.unauthorized,
        builder: (context, state) => const UnauthorizedPage(),
      ),
      GoRoute(
        path: AppRoutes.mobileOnly,
        builder: (context, state) => const MobileOnlyPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'account',
            builder: (context, state) => const AccountInfoPage(),
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const AccountProfilePage(),
          ),
          GoRoute(
            path: 'language',
            builder: (context, state) => const LanguagePage(),
          ),
          GoRoute(
            path: 'storage',
            builder: (context, state) => const StoragePage(),
          ),
          GoRoute(
            path: 'version',
            builder: (context, state) => const VersionInfoPage(),
          ),
          GoRoute(
            path: 'updates',
            builder: (context, state) => const AutoUpdatePage(),
          ),
          GoRoute(
            path: 'help',
            builder: (context, state) => const HelpCenterPage(),
          ),
          GoRoute(
            path: 'contact',
            builder: (context, state) => const ContactPage(),
          ),
          GoRoute(
            path: 'feedback',
            builder: (context, state) => const FeedbackPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) =>
            const LegalPage(kind: LegalDocumentKind.privacy),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (context, state) =>
            const LegalPage(kind: LegalDocumentKind.terms),
      ),
    ],
  );
}
