import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'providers/dashboard_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/business_provider.dart';
import 'providers/stock_provider.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/products_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/vendors_screen.dart';
import 'screens/invoices_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stock_entries_screen.dart';
import 'screens/expired_screen.dart';
import 'screens/add_product_screen.dart';
import 'screens/product_details_screen.dart';
import 'screens/restock_screen.dart';
import 'screens/add_stock_screen.dart';
import 'screens/stock_entry_detail_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/security_settings_screen.dart';
import 'screens/change_password_screen.dart';
import 'screens/create_invoice_screen.dart';
import 'screens/invoice_detail_screen.dart';
import 'screens/customer_ledger_screen.dart';
import 'screens/vendor_ledger_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/today_due_screen.dart';
import 'screens/defaulters_screen.dart';
import 'models/product.dart';
import 'models/vendor.dart';

import 'screens/main_screen.dart';

import 'providers/stock_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
        ChangeNotifierProvider(create: (_) => VendorProvider()),
        ChangeNotifierProvider(create: (_) => InvoiceProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => StockProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
    final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

    final GoRouter router = GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/splash',
      refreshListenable: Provider.of<AuthProvider>(context, listen: false),
      redirect: (context, state) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final bool isLoggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/signup' || state.matchedLocation == '/splash' || state.matchedLocation == '/otp';

        if (!authProvider.isAuthenticated) {
          return isLoggingIn ? null : '/login';
        }

        if (isLoggingIn) {
          return '/home';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/signup',
          builder: (context, state) => const SignupScreen(),
        ),
        GoRoute(
          path: '/otp',
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return OtpScreen(userData: data);
          },
        ),
        // Shell route for bottom navigation
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainScreen(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/products',
                  builder: (context, state) => const ProductsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/stock',
                  builder: (context, state) => const StockEntriesScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/expired',
                  builder: (context, state) => const ExpiredScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/invoices',
                  builder: (context, state) => const InvoicesScreen(),
                ),
              ],
            ),
          ],
        ),
        // Other standalone routes
        GoRoute(
          path: '/products/add',
          builder: (context, state) => const AddProductScreen(),
        ),
        GoRoute(
          path: '/products/edit',
          builder: (context, state) => AddProductScreen(product: state.extra as Product),
        ),
        GoRoute(
          path: '/products/details',
          builder: (context, state) => ProductDetailsScreen(product: state.extra as Product),
        ),
        GoRoute(
          path: '/products/restock',
          builder: (context, state) => RestockScreen(product: state.extra as Product),
        ),
        GoRoute(
          path: '/inventory/stock-logs',
          builder: (context, state) => const StockEntriesScreen(),
        ),
        GoRoute(
          path: '/inventory/add-stock',
          builder: (context, state) => const AddStockScreen(),
        ),
        GoRoute(
          path: '/inventory/stock-details',
          builder: (context, state) => StockEntryDetailScreen(entry: state.extra as Map<String, dynamic>),
        ),
        GoRoute(
          path: '/add-stock',
          builder: (context, state) => const AddStockScreen(),
        ),
        GoRoute(
          path: '/billing',
          builder: (context, state) => const CreateInvoiceScreen(),
        ),
        GoRoute(
          path: '/change-password',
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/security-settings',
          builder: (context, state) => const SecuritySettingsScreen(),
        ),
        GoRoute(
          path: '/customers',
          builder: (context, state) => CustomersScreen(filter: state.uri.queryParameters['filter']),
        ),
        GoRoute(
          path: '/vendors',
          builder: (context, state) => const VendorsScreen(),
        ),
        GoRoute(
          path: '/invoices/details/:id',
          builder: (context, state) => InvoiceDetailScreen(invoiceId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/customers/ledger/:id',
          builder: (context, state) => CustomerLedgerScreen(customerId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/today-due',
          builder: (context, state) => const TodayDueScreen(),
        ),
        GoRoute(
          path: '/defaulters',
          builder: (context, state) => const DefaultersScreen(),
        ),
        GoRoute(
          path: '/vendors/ledger',
          builder: (context, state) => VendorLedgerScreen(vendor: state.extra as Vendor),
        ),
      ],
    );

    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        return MaterialApp.router(
          key: ValueKey(authProvider.languageCode),
          title: 'Krishi Seva',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1B5E20),
              primary: const Color(0xFF1B5E20),
              secondary: const Color(0xFFFFB300),
              surface: Colors.white,
              background: const Color(0xFFF4F7F5),
            ),
            textTheme: GoogleFonts.poppinsTextTheme(),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE0E4DF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE0E4DF)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF1B5E20), width: 2),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                shadowColor: const Color(0xFF1B5E20).withOpacity(0.3),
              ),
            ),
          ),
          routerConfig: router,
        );
      }
    );
  }
}
