import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/services/api_client.dart';
import 'core/services/token_storage.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/purchase_provider.dart';
import 'providers/report_provider.dart';
import 'providers/sales_provider.dart';
import 'providers/stock_provider.dart';
import 'providers/user_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/dashboard_repository.dart';
import 'repositories/purchase_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/sales_repository.dart';
import 'repositories/stock_repository.dart';
import 'repositories/user_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Data locale Indonesia wajib dimuat agar DateFormat('...', 'id_ID') tidak gagal.
  await initializeDateFormatting('id_ID');

  final apiClient = ApiClient();
  final tokenStorage = TokenStorage();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(apiClient, tokenStorage, AuthRepository(apiClient)),
        ),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => CatalogProvider(CatalogRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => DashboardProvider(DashboardRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => SalesProvider(SalesRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => PurchaseProvider(PurchaseRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => StockProvider(StockRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => ReportProvider(ReportRepository(apiClient))),
        ChangeNotifierProvider(create: (_) => UserProvider(UserRepository(apiClient))),
      ],
      child: const ToyStoreApp(),
    ),
  );
}
