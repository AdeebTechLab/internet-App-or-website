import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/history_screen.dart';
import '../screens/support_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/payment_challan_screen.dart';
import '../screens/upload_receipt_screen.dart';
import '../screens/packages_screen.dart';
import '../screens/notifications_screen.dart';
import '../widgets/bottom_nav_bar.dart';

import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/admin/admin_user_details_screen.dart';
import '../screens/admin/admin_transactions_screen.dart';
import '../screens/admin/admin_tickets_screen.dart';
import '../screens/admin/admin_settings_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final goRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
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
      path: '/packages',
      builder: (context, state) => const PackagesScreen(),
    ),
    GoRoute(
      path: '/challan',
      builder: (context, state) {
        final package = state.extra as Map<String, dynamic>?;
        return PaymentChallanScreen(packageData: package);
      },
    ),
    GoRoute(
      path: '/upload_receipt',
      builder: (context, state) {
        final package = state.extra as Map<String, dynamic>?;
        return UploadReceiptScreen(packageData: package);
      },
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) {
        final target = state.extra as String? ?? 'admin';
        return NotificationsScreen(target: target);
      },
    ),
    GoRoute(
      path: '/admin-user-details',
      builder: (context, state) {
        final Map<String, dynamic> extra = state.extra as Map<String, dynamic>;
        final String userId = extra['userId'] as String;
        final Map<String, dynamic> userData = extra['userData'] as Map<String, dynamic>;
        return AdminUserDetailsScreen(userId: userId, initialUserData: userData);
      },
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return ScaffoldWithNavBar(child: child);
      },
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/history',
          builder: (context, state) => const HistoryScreen(),
        ),
        GoRoute(
          path: '/support',
          builder: (context, state) => const SupportScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => ProfileScreen(),
        ),
      ],
    ),
    ShellRoute(
      builder: (context, state, child) {
        return AdminScaffoldWithNavBar(child: child);
      },
      routes: [
        GoRoute(
          path: '/admin-dashboard',
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/admin-users',
          builder: (context, state) => const AdminUsersScreen(),
        ),
        GoRoute(
          path: '/admin-transactions',
          builder: (context, state) => const AdminTransactionsScreen(),
        ),
        GoRoute(
          path: '/admin-tickets',
          builder: (context, state) => const AdminTicketsScreen(),
        ),
        GoRoute(
          path: '/admin-settings',
          builder: (context, state) => const AdminSettingsScreen(),
        ),
      ],
    ),
  ],
);


class ScaffoldWithNavBar extends StatefulWidget {
  final Widget child;

  const ScaffoldWithNavBar({
    super.key,
    required this.child,
  });

  @override
  State<ScaffoldWithNavBar> createState() => _ScaffoldWithNavBarState();
}

class _ScaffoldWithNavBarState extends State<ScaffoldWithNavBar> {
  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/history')) return 1;
    if (location.startsWith('/support')) return 2;
    if (location.startsWith('/profile')) return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/history');
        break;
      case 2:
        context.go('/support');
        break;
      case 3:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: _calculateSelectedIndex(context),
        onTap: (int idx) => _onItemTapped(idx, context),
      ),
    );
  }
}

class AdminScaffoldWithNavBar extends StatefulWidget {
  final Widget child;
  const AdminScaffoldWithNavBar({super.key, required this.child});

  @override
  State<AdminScaffoldWithNavBar> createState() => _AdminScaffoldWithNavBarState();
}

class _AdminScaffoldWithNavBarState extends State<AdminScaffoldWithNavBar> {
  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/admin-dashboard')) return 0;
    if (location.startsWith('/admin-users')) return 1;
    if (location.startsWith('/admin-transactions')) return 2;
    if (location.startsWith('/admin-tickets')) return 3;
    if (location.startsWith('/admin-settings')) return 4;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0: context.go('/admin-dashboard'); break;
      case 1: context.go('/admin-users'); break;
      case 2: context.go('/admin-transactions'); break;
      case 3: context.go('/admin-tickets'); break;
      case 4: context.go('/admin-settings'); break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _calculateSelectedIndex(context),
        onTap: (int idx) => _onItemTapped(idx, context),
        selectedItemColor: const Color(0xFF004AC6),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Txns'),
          BottomNavigationBarItem(icon: Icon(Icons.support_agent), label: 'Tickets'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
