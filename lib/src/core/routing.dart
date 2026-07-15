import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../features/auth/auth_service.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_verification_screen.dart';
import '../features/auth/kyc_flow_screen.dart';
import '../features/home/home_dashboard_screen.dart';
import '../features/transfer/amount_entry_screen.dart';
import '../features/transfer/confirmation_screen.dart';
import '../features/recipients/recipient_select_screen.dart';
import '../features/recipients/add_recipient_screen.dart';
import '../features/recipients/recipient.dart';
import '../features/history/history_screen.dart';
import '../features/recurring/setup_recurring_screen.dart';
import '../features/recurring/recurring_list_screen.dart';
import '../features/funding/funding_screen.dart';
import '../features/funding/add_bank_screen.dart';
import '../features/funding/add_card_screen.dart';
import '../features/profile/profile_screen.dart';

part 'routing.g.dart';

@riverpod
GoRouter router(RouterRef ref) {
  final authState = ref.watch(authServiceProvider);

  return GoRouter(
    initialLocation: '/welcome',
    redirect: (context, state) {
      return redirectForAuthState(authState, state.uri.path);
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return Scaffold(
            body: child,
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE7EDF5))),
              ),
              child: NavigationBar(
                selectedIndex: _calculateSelectedIndex(state.uri.path),
                onDestinationSelected: (index) => _onItemTapped(index, context),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: 'Activity',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.people_outline_rounded),
                    selectedIcon: Icon(Icons.people_rounded),
                    label: 'Recipients',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          );
        },
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const HomeDashboardScreen(),
          ),
          GoRoute(
            path: '/send',
            builder: (context, state) => const AmountEntryScreen(),
          ),
          GoRoute(
            path: '/history',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: '/recipients',
            builder: (context, state) => const RecipientSelectScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) => const OtpVerificationScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/kyc', builder: (context, state) => const KycFlowScreen()),
      GoRoute(
        path: '/select-recipient',
        builder: (context, state) => const RecipientSelectScreen(),
      ),
      GoRoute(
        path: '/add-recipient',
        builder: (context, state) => const AddRecipientScreen(),
      ),
      GoRoute(
        path: '/confirm',
        builder: (context, state) {
          final recipient = state.extra as Recipient?;
          final amount =
              double.tryParse(state.uri.queryParameters['amount'] ?? '0') ?? 0;
          if (recipient == null) {
            return const Scaffold(
              body: Center(child: Text('Error: No recipient selected')),
            );
          }
          return ConfirmationScreen(recipient: recipient, amountUsd: amount);
        },
      ),
      GoRoute(
        path: '/setup-recurring',
        builder: (context, state) => const SetupRecurringScreen(),
      ),
      GoRoute(
        path: '/recurring',
        builder: (context, state) => const RecurringListScreen(),
      ),
      GoRoute(
        path: '/funding',
        builder: (context, state) => const FundingScreen(),
      ),
      GoRoute(
        path: '/add-bank',
        builder: (context, state) => const AddBankScreen(),
      ),
      GoRoute(
        path: '/add-card',
        builder: (context, state) => const AddCardScreen(),
      ),
    ],
  );
}

String? redirectForAuthState(AuthState authState, String path) {
  const publicAuthRoutes = ['/welcome', '/signup', '/login'];
  final isPublicAuthRoute = publicAuthRoutes.contains(path);

  if (!authState.isAuthenticated) {
    return isPublicAuthRoute ? null : '/welcome';
  }

  if (!authState.isOtpVerified) {
    return path == '/otp' ? null : '/otp';
  }

  if (path == '/otp') {
    return authState.kycStatus == KycStatus.approved ? '/' : '/kyc';
  }

  final inKyc = path == '/kyc';
  if (authState.kycStatus != KycStatus.approved) {
    return inKyc ? null : '/kyc';
  }

  if (isPublicAuthRoute || inKyc) {
    return '/';
  }

  return null;
}

int _calculateSelectedIndex(String location) {
  if (location == '/history') return 1;
  if (location == '/recipients') return 2;
  if (location == '/profile') return 3;
  return 0;
}

void _onItemTapped(int index, BuildContext context) {
  switch (index) {
    case 0:
      context.go('/');
      break;
    case 1:
      context.go('/history');
      break;
    case 2:
      context.go('/recipients');
      break;
    case 3:
      context.go('/profile');
      break;
  }
}
