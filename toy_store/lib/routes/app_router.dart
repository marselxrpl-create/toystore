import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/inventory/categories_screen.dart';
import '../screens/inventory/product_detail_screen.dart';
import '../screens/inventory/product_form_screen.dart';
import '../screens/inventory/products_screen.dart';
import '../screens/inventory/stock_history_screen.dart';
import '../screens/inventory/stock_movement_screen.dart';
import '../screens/profile/expenses_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/users_screen.dart';
import '../screens/purchases/purchase_detail_screen.dart';
import '../screens/purchases/purchase_form_screen.dart';
import '../screens/purchases/purchases_screen.dart';
import '../screens/purchases/suppliers_screen.dart';
import '../screens/reports/profit_loss_screen.dart';
import '../screens/reports/purchase_report_screen.dart';
import '../screens/reports/reports_hub_screen.dart';
import '../screens/reports/sales_report_screen.dart';
import '../screens/reports/stock_report_screen.dart';
import '../screens/sales/checkout_screen.dart';
import '../screens/sales/pos_screen.dart';
import '../screens/sales/receipt_screen.dart';
import '../screens/sales/sales_history_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../widgets/app_shell.dart';

/// Halaman yang hanya boleh dibuka owner.
const List<String> _ownerOnly = [
  '/reports',
  '/users',
  '/expenses',
];

/// Halaman yang hanya boleh dibuka owner dan admin.
const List<String> _staffOnly = [
  '/inventory',
  '/categories',
  '/stock',
  '/purchases',
  '/suppliers',
];

/// Halaman yang mengubah data: owner hanya boleh melihat.
const List<String> _adminOnly = [
  '/inventory/new',
  '/inventory/edit',
  '/stock/movement',
  '/purchases/new',
];

GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;

      if (!auth.initialized) {
        return location == '/splash' ? null : '/splash';
      }

      if (!auth.isLoggedIn) {
        return location == '/login' ? null : '/login';
      }

      if (location == '/login' || location == '/splash') {
        return '/dashboard';
      }

      if (_ownerOnly.any(location.startsWith) && !auth.isOwner) {
        return '/dashboard';
      }

      if (_staffOnly.any(location.startsWith) && !auth.canManageMasterData) {
        return '/dashboard';
      }

      // Owner hanya boleh melihat data stok dan pembelian.
      final ownerReadOnlyEdit = RegExp(r'^/inventory/\d+/edit$').hasMatch(location);
      final ownerReadOnlyCreate = [
        '/inventory/new',
        '/stock/movement',
        '/purchases/new',
      ].any(location.startsWith);
      if ((ownerReadOnlyCreate || ownerReadOnlyEdit) && auth.isOwner) {
        return '/dashboard';
      }

      final isProductEdit = RegExp(r'^/inventory/\d+/edit$').hasMatch(location);
      if ((_adminOnly.any(location.startsWith) || isProductEdit) && !auth.isAdmin) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(path: '/pos', builder: (context, state) => const PosScreen()),
          GoRoute(
            path: '/inventory',
            builder: (context, state) => const ProductsScreen(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsHubScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/categories',
            builder: (context, state) => const CategoriesScreen(),
          ),
          GoRoute(
            path: '/stock/history',
            builder: (context, state) => const StockHistoryScreen(),
          ),
          GoRoute(
            path: '/suppliers',
            builder: (context, state) => const SuppliersScreen(),
          ),
          GoRoute(
            path: '/purchases',
            builder: (context, state) => const PurchasesScreen(),
          ),
          GoRoute(
            path: '/reports/sales',
            builder: (context, state) => const SalesReportScreen(),
          ),
          GoRoute(
            path: '/reports/profit-loss',
            builder: (context, state) => const ProfitLossScreen(),
          ),
          GoRoute(
            path: '/reports/stock',
            builder: (context, state) => const StockReportScreen(),
          ),
          GoRoute(
            path: '/reports/purchases',
            builder: (context, state) => const PurchaseReportScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => CheckoutScreen(
          customerId: int.tryParse(state.uri.queryParameters['customerId'] ?? ''),
          customerName: state.uri.queryParameters['customerName'],
        ),
      ),
      GoRoute(
        path: '/checkout/direct',
        builder: (context, state) => CheckoutScreen(
          directProductId: int.tryParse(
            state.uri.queryParameters['productId'] ?? '',
          ),
          directQuantity: int.tryParse(
            state.uri.queryParameters['quantity'] ?? '',
          ),
          customerId: int.tryParse(state.uri.queryParameters['customerId'] ?? ''),
          customerName: state.uri.queryParameters['customerName'],
        ),
      ),
      GoRoute(
        path: '/receipt/:id',
        builder: (context, state) => ReceiptScreen(
          saleId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/sales-history',
        builder: (context, state) => const SalesHistoryScreen(),
      ),
      GoRoute(
        path: '/inventory/new',
        builder: (context, state) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/inventory/:id',
        builder: (context, state) => ProductDetailScreen(
          productId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/inventory/:id/edit',
        builder: (context, state) => ProductFormScreen(
          productId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/stock/movement',
        builder: (context, state) => const StockMovementScreen(),
      ),
      GoRoute(
        path: '/purchases/new',
        builder: (context, state) => const PurchaseFormScreen(),
      ),
      GoRoute(
        path: '/purchases/:id',
        builder: (context, state) => PurchaseDetailScreen(
          purchaseId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(path: '/users', builder: (context, state) => const UsersScreen()),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpensesScreen(),
      ),
    ],
  );
}
