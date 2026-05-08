// Tujuan: Konfigurasi router, theme global, dan shell aplikasi dengan redirect auth berbasis role.
// Caller: main.dart sebagai root widget app.
// Dependensi: GoRouter, authProvider, AppTheme, seluruh screen utama.
// Main Functions: AppState.initState, _buildRouter, redirect route guard, build.
// Side Effects: Mengarahkan user ke login/dashboard sesuai status auth saat navigasi tanpa me-reset route aktif saat state auth berubah, sambil memberi ruang untuk flow transisi pasca-register yang dikelola screen.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_provider/register_provider_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/booking/booking_detail_screen.dart';
import 'screens/booking/booking_list_screen.dart';
import 'screens/booking/booking_order_screen.dart';
import 'screens/dashboard/admin_dashboard_screen.dart';
import 'screens/dashboard/admin_provider_detail_screen.dart';
import 'screens/dashboard/provider_dashboard_screen.dart';
import 'screens/dashboard/user_dashboard_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/admin_profile_screen.dart';
import 'screens/profile/provider_profile_screen.dart';
import 'screens/profile/user_profile_screen.dart';
import 'screens/provider/detail_screen.dart';
import 'screens/provider/search_screen.dart';
import 'theme/app_theme.dart';
import 'utils/constants.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final ValueNotifier<int> _routerRefreshNotifier;
  late final GoRouter _router;
  ProviderSubscription<AuthState>? _authSubscription;

  String _dashboardPathForRole(String? role) {
    switch (role) {
      case 'provider':
        return '/dashboard/provider';
      case 'admin':
        return '/dashboard/admin';
      default:
        return '/dashboard/user';
    }
  }

  @override
  void initState() {
    super.initState();
    _routerRefreshNotifier = ValueNotifier<int>(0);
    _router = _buildRouter();
    _authSubscription = ref.listenManual<AuthState>(
      authProvider,
      (previous, next) {
      _routerRefreshNotifier.value++;
      },
    );
  }

  @override
  void dispose() {
    _authSubscription?.close();
    _routerRefreshNotifier.dispose();
    super.dispose();
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: _routerRefreshNotifier,
      redirect: (context, state) {
        final auth = ref.read(authProvider);
        if (!auth.initialized) {
          return '/';
        }

        final location = state.matchedLocation;
        final inAuth = location.startsWith('/auth');
        final protected =
            location.startsWith('/dashboard') ||
            location.startsWith('/bookings') ||
            location == '/booking/new' ||
            location == '/profile' ||
          location == '/provider/profile' ||
          location == '/admin/profile';

        if (location == '/profile') {
          switch (auth.user?.role) {
            case 'admin':
              return '/admin/profile';
            case 'provider':
              return '/provider/profile';
            default:
              break;
          }
        }

        if (!auth.isAuthenticated && protected) {
          return '/auth/login';
        }

        final allowAuthOwnedTransition = location == '/auth/register';

        if (auth.isAuthenticated &&
            (location == '/' || (inAuth && !allowAuthOwnedTransition))) {
          return _dashboardPathForRole(auth.user?.role);
        }

        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/auth/login', builder: (_, _) => const LoginScreen()),
        GoRoute(
          path: '/auth/register',
          builder: (_, _) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/auth/register-provider',
          builder: (_, _) => const RegisterProviderScreen(),
        ),
        GoRoute(
          path: '/providers',
          builder: (_, _) => const ProviderSearchScreen(),
        ),
        GoRoute(
          path: '/providers/:id',
          builder: (_, state) => ProviderDetailScreen(
            providerId: state.pathParameters['id'] ?? '',
            seedProvider: state.extra is ProviderProfile
                ? state.extra as ProviderProfile
                : null,
          ),
        ),
        GoRoute(
          path: '/booking/new',
          builder: (_, state) => BookingOrderScreen(
            providerId: state.uri.queryParameters['providerId'],
          ),
        ),
        GoRoute(
          path: '/bookings',
          builder: (_, _) => const BookingListScreen(),
        ),
        GoRoute(
          path: '/bookings/:id',
          builder: (_, state) =>
              BookingDetailScreen(bookingId: state.pathParameters['id'] ?? ''),
        ),
        GoRoute(
          path: '/dashboard/user',
          builder: (_, _) => const UserDashboardScreen(),
        ),
        GoRoute(
          path: '/dashboard/provider',
          builder: (_, _) => const ProviderDashboardScreen(),
        ),
        GoRoute(
          path: '/provider/profile',
          builder: (_, _) => const ProviderProfileScreen(),
        ),
        GoRoute(
          path: '/dashboard/admin',
          builder: (_, _) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/dashboard/admin/providers/:id',
          builder: (_, state) => AdminProviderDetailScreen(
            providerId: state.pathParameters['id'] ?? '',
            seedProvider: state.extra is ProviderProfile
                ? state.extra as ProviderProfile
                : null,
          ),
        ),
        GoRoute(
          path: '/admin/profile',
          builder: (_, _) => const AdminProfileScreen(),
        ),
        GoRoute(path: '/profile', builder: (_, _) => const UserProfileScreen()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      routerConfig: _router,
    );
  }
}
