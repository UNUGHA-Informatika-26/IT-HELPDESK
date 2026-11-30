import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/app_constants.dart';
import 'features/auth/auth_screens.dart';
import 'features/admin/admin_screens.dart';
import 'features/employee/employee_screens.dart';
import 'providers/auth_provider.dart';

GoRouter createAppRouter(AuthProvider authProvider) {
  late final GoRouter router;

  Widget backToHome(Widget child, String homePath) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) router.go(homePath);
        },
        child: child,
      );

  router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (authProvider.isChecking) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final isAuthRoute = {
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.resetPassword,
      }.contains(location);
      if (!authProvider.isSignedIn) {
        return location.startsWith('/employee') || location.startsWith('/admin')
            ? AppRoutes.login
            : null;
      }

      if (isAuthRoute) {
        final user = authProvider.user;
        if (user == null) return AppRoutes.login;
        return user.isAdmin ? AppRoutes.adminHome : AppRoutes.employeeHome;
      }
      final user = authProvider.user;
      if (user == null) return AppRoutes.login;
      if (location.startsWith('/admin') && !user.isAdmin) {
        return AppRoutes.accessDenied;
      }
      if (location.startsWith('/employee') && user.isAdmin) {
        return AppRoutes.accessDenied;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const PopScope<Object?>(
          canPop: false,
          child: LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterEmployeeScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.accessDenied,
        builder: (context, state) => const AccessDeniedScreen(),
      ),
      GoRoute(
        path: AppRoutes.employeeHome,
        builder: (context, state) => const EmployeeDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.employeeTickets,
        builder: (context, state) => backToHome(
          const EmployeeTicketsScreen(),
          AppRoutes.employeeHome,
        ),
      ),
      GoRoute(
        path: AppRoutes.employeeNotifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.createTicket,
        builder: (context, state) => const CreateTicketScreen(),
      ),
      GoRoute(
        path: AppRoutes.editTicket,
        builder: (context, state) =>
            EditTicketScreen(ticketId: state.pathParameters['ticketId']!),
      ),
      GoRoute(
        path: AppRoutes.employeeTicketDetail,
        builder: (context, state) => TicketDetailScreen(
          ticketId: state.pathParameters['ticketId']!,
          isAdmin: false,
          successMessage: state.extra as String?,
        ),
      ),
      GoRoute(
        path: AppRoutes.employeeProfile,
        builder: (context, state) => backToHome(
          const ProfileScreen(isAdmin: false),
          AppRoutes.employeeHome,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminHome,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminTickets,
        builder: (context, state) => backToHome(
          const AdminTicketsScreen(),
          AppRoutes.adminHome,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminTicketDetail,
        builder: (context, state) => TicketDetailScreen(
          ticketId: state.pathParameters['ticketId']!,
          isAdmin: true,
          successMessage: state.extra as String?,
        ),
      ),
      GoRoute(
        path: AppRoutes.reports,
        builder: (context, state) => backToHome(
          const AdminReportsScreen(),
          AppRoutes.adminHome,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminProfile,
        builder: (context, state) => backToHome(
          const ProfileScreen(isAdmin: true),
          AppRoutes.adminHome,
        ),
      ),
    ],
  );
  return router;
}
