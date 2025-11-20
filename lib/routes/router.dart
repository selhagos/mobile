import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/home_page.dart';
import '../screens/auth/login_page.dart';
import '../screens/auth/admin_login_page.dart';
import '../screens/auth/mother_register_page.dart';
import '../screens/dashboards/admin_dashboard.dart';
import '../screens/dashboards/mother_dashboard.dart';
import '../screens/dashboards/physician_dashboard.dart';
import '../screens/dashboards/fpworker_dashboard.dart';
import '../screens/auth/fpworker_register_page.dart';
import '../screens/auth/physician_register_page.dart';
import '../screens/user_management/user_detail_page.dart';
import '../screens/chat/mother_chat_list_screen.dart';
import '../screens/symptoms/symptom_report_screen.dart'; // NEW
import '../screens/symptoms/mother_advice_screen.dart'; // NEW
import '../screens/symptoms/physician/physician_symptoms_screen.dart'; // NEW
import '../screens/symptoms/physician/give_advice_screen.dart'; // NEW
import '../screens/appointments/appointment_booking_screen.dart'; // NEW
import '../screens/advice/advice_request_screen.dart'; // NEW

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      try {
        // Use Provider.of with listen: false for GoRouter redirect
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final isLoggedIn = authProvider.isLoggedIn;
        final userRole = authProvider.userRole;

        final currentPath = state.uri.path;
        final isLoginPage = currentPath.startsWith('/login');
        final isHomePage = currentPath == '/';
        final isRegisterPage = currentPath.contains('-register');
        final isDashboardPage = currentPath.contains('-dashboard');
        final isUserDetailsPage = currentPath == '/user-details';
        final isMotherChatListPage = currentPath == '/mother-chats';

        // NEW: Symptom-related routes
        final isSymptomReportPage = currentPath == '/mother-report-symptom';
        final isMotherAdvicePage = currentPath == '/mother-advice';
        final isPhysicianSymptomsPage = currentPath == '/physician-symptoms';
        final isGiveAdvicePage = currentPath == '/give-advice';
        final isAppointmentBookingPage = currentPath == '/appointment-booking';
        final isAdviceRequestPage = currentPath == '/advice-request';

        // Allow access to public routes (home, login, register) without restrictions
        if (isHomePage || isLoginPage || isRegisterPage) {
          return null;
        }

        // If user is not logged in and trying to access protected routes
        if (!isLoggedIn &&
            (isDashboardPage ||
                isUserDetailsPage ||
                isMotherChatListPage ||
                isSymptomReportPage ||
                isMotherAdvicePage ||
                isPhysicianSymptomsPage ||
                isGiveAdvicePage ||
                isAppointmentBookingPage ||
                isAdviceRequestPage)) {
          return '/';
        }

        // If user is logged in but not admin and trying to access admin-only routes
        if (isLoggedIn &&
            (isUserDetailsPage || currentPath == '/admin-dashboard') &&
            userRole != 'admin') {
          return _getExpectedDashboard(userRole);
        }

        // If user is logged in but not mother and trying to access mother-only routes
        if (isLoggedIn &&
            (isMotherChatListPage ||
                isSymptomReportPage ||
                isMotherAdvicePage ||
                isAppointmentBookingPage ||
                isAdviceRequestPage) &&
            userRole != 'mother') {
          return _getExpectedDashboard(userRole);
        }

        // If user is logged in but not physician and trying to access physician-only routes
        if (isLoggedIn &&
            (isPhysicianSymptomsPage || isGiveAdvicePage) &&
            userRole != 'physician') {
          return _getExpectedDashboard(userRole);
        }

        // If user is logged in and trying to access their specific dashboard
        if (isLoggedIn && isDashboardPage) {
          final expectedDashboard = _getExpectedDashboard(userRole);
          if (currentPath != expectedDashboard) {
            return expectedDashboard;
          }
        }

        return null;
      } catch (e) {
        // If there's any error in redirect logic, allow navigation to proceed
        print('⚠️ Redirect error: $e, allowing navigation to continue');
        return null;
      }
    },
    routes: [
      // HOME ROUTE
      GoRoute(
        path: '/',
        name: 'home',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const HomePage(),
        ),
      ),

      // ADMIN LOGIN ROUTE
      GoRoute(
        path: '/login/admin',
        name: 'admin-login',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const AdminLoginPage(),
        ),
      ),

      // ROLE-BASED LOGIN ROUTES
      GoRoute(
        path: '/login/:role',
        name: 'login',
        pageBuilder: (context, state) {
          final role = state.pathParameters['role']!;
          return MaterialPage(
            key: state.pageKey,
            child: LoginPage(role: role),
          );
        },
      ),

      // GENERAL LOGIN ROUTE (fallback)
      GoRoute(
        path: '/login',
        name: 'general-login',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const LoginPage(role: 'mother'), // Default role
        ),
      ),

      // REGISTRATION ROUTES
      GoRoute(
        path: '/mother-register',
        name: 'mother-register',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MotherRegisterPage(),
        ),
      ),
      GoRoute(
        path: '/physician-register',
        name: 'physician-register',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const PhysicianRegisterPage(),
        ),
      ),
      GoRoute(
        path: '/fpworker-register',
        name: 'fpworker-register',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const FPWorkerRegisterPage(),
        ),
      ),

      // DASHBOARD ROUTES
      GoRoute(
        path: '/admin-dashboard',
        name: 'admin-dashboard',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const AdminDashboard(),
        ),
      ),
      GoRoute(
        path: '/mother-dashboard',
        name: 'mother-dashboard',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MotherDashboard(),
        ),
      ),
      GoRoute(
        path: '/physician-dashboard',
        name: 'physician-dashboard',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const PhysicianDashboard(),
        ),
      ),
      GoRoute(
        path: '/fpworker-dashboard',
        name: 'fpworker-dashboard',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const FPWorkerDashboard(),
        ),
      ),

      // MOTHER CHAT LIST ROUTE
      GoRoute(
        path: '/mother-chats',
        name: 'mother-chats',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MotherChatListScreen(),
        ),
      ),

      // ==================== SYMPTOM REPORTING ROUTES ====================

      // MOTHER: Report Symptoms
      GoRoute(
        path: '/mother-report-symptom',
        name: 'mother-report-symptom',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const SymptomReportScreen(),
        ),
      ),

      // MOTHER: View Medical Advice
      GoRoute(
        path: '/mother-advice',
        name: 'mother-advice',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MotherAdviceScreen(),
        ),
      ),

      // PHYSICIAN: View Patient Symptoms
      GoRoute(
        path: '/physician-symptoms',
        name: 'physician-symptoms',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const PhysicianSymptomsScreen(),
        ),
      ),

      // PHYSICIAN: Give Advice for a Symptom
      GoRoute(
        path: '/give-advice',
        name: 'give-advice',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MaterialPage(
            key: state.pageKey,
            child: GiveAdviceScreen(
              symptom: extra?['symptom'], // Pass symptom object
            ),
          );
        },
      ),

      // APPOINTMENT BOOKING ROUTE
      GoRoute(
        path: '/appointment-booking',
        name: 'appointment-booking',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MaterialPage(
            key: state.pageKey,
            child: AppointmentBookingScreen(
              motherId: extra?['motherId']?.toString() ?? '',
              assignedProviders: extra?['assignedProviders'] ?? {},
            ),
          );
        },
      ),

      // ADVICE REQUEST ROUTE
      GoRoute(
        path: '/advice-request',
        name: 'advice-request',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MaterialPage(
            key: state.pageKey,
            child: AdviceRequestScreen(
              motherId: extra?['motherId']?.toString() ?? '',
              assignedProviders: extra?['assignedProviders'] ?? {},
            ),
          );
        },
      ),

      // USER DETAILS ROUTE (Admin only)
      GoRoute(
        path: '/user-details',
        name: 'user-details',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MaterialPage(
            key: state.pageKey,
            child: UserDetailPage(
              userId: extra?['userId']?.toString() ?? '',
              collection: extra?['collection']?.toString() ?? '',
            ),
          );
        },
      ),
    ],
    errorPageBuilder: (context, state) => MaterialPage(
      key: state.pageKey,
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Page Not Found',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'The page you are looking for does not exist.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Path: ${state.uri.path}',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  // Helper method to get the expected dashboard path for a user role
  static String _getExpectedDashboard(String? userRole) {
    switch (userRole) {
      case 'admin':
        return '/admin-dashboard';
      case 'mother':
        return '/mother-dashboard';
      case 'physician':
        return '/physician-dashboard';
      case 'fpworker':
        return '/fpworker-dashboard';
      default:
        return '/';
    }
  }
}

// Export the router for main.dart
final GoRouter router = AppRouter.router;
