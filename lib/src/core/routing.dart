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
import '../features/transfer/transfer_success_screen.dart';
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
import '../features/profile/two_factor_auth_screen.dart';
import '../features/profile/notifications_screen.dart';
import '../features/profile/limits_screen.dart';
import '../features/profile/billing_screen.dart';
import '../features/profile/audit_log_screen.dart';
import '../features/profile/referral_screen.dart';
import '../features/history/transfer_detail_screen.dart';
import '../features/history/transaction.dart';
import '../shared/theme/app_theme.dart';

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
            extendBody: true,
            body: child,
            bottomNavigationBar: _SendrShellNav(
              selectedIndex: _calculateSelectedIndex(state.uri.path),
              onDestinationSelected: (index) => _onItemTapped(index, context),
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
        path: '/transfer-success',
        builder: (context, state) {
          final payload = state.extra as Map<String, dynamic>?;
          final recipient = payload?['recipient'] as Recipient?;
          final transaction = payload?['transaction'] as Transaction?;
          if (recipient == null || transaction == null) {
            return const Scaffold(
              body: Center(child: Text('Error: Missing transfer data')),
            );
          }
          return TransferSuccessScreen(
            recipient: recipient,
            transaction: transaction,
          );
        },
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
      GoRoute(
        path: '/two-factor',
        builder: (context, state) => const TwoFactorAuthScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/limits',
        builder: (context, state) => const LimitsScreen(),
      ),
      GoRoute(
        path: '/billing',
        builder: (context, state) => const BillingScreen(),
      ),
      GoRoute(
        path: '/audit-log',
        builder: (context, state) => const AuditLogScreen(),
      ),
      GoRoute(
        path: '/referral',
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: '/transfer-detail',
        builder: (context, state) {
          final transaction = state.extra as Transaction?;
          if (transaction == null) {
            return const Scaffold(
              body: Center(child: Text('Error: No transaction data')),
            );
          }
          return TransferDetailScreen(transaction: transaction);
        },
      ),
    ],
  );
}

String? redirectForAuthState(AuthState authState, String path) {
  const publicAuthRoutes = ['/welcome', '/signup', '/login'];
  const onboardingRoutes = ['/otp', '/kyc'];
  final isPublicAuthRoute = publicAuthRoutes.contains(path);

  // 1. Unauthenticated users can only access public auth routes (/welcome, /signup, /login)
  if (!authState.isAuthenticated) {
    return isPublicAuthRoute ? null : '/welcome';
  }

  // 2. Authenticated users MUST complete OTP verification
  if (!authState.isOtpVerified) {
    return path == '/otp' ? null : '/otp';
  }

  // 3. Authenticated users with verified OTP MUST complete KYC if not yet approved
  if (authState.kycStatus != KycStatus.approved) {
    return path == '/kyc' ? null : '/kyc';
  }

  // 4. Fully onboarded users (authenticated, OTP verified, KYC approved)
  // should not visit public auth or onboarding screens — redirect to home '/'
  if (isPublicAuthRoute || onboardingRoutes.contains(path)) {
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

class _SendrShellNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const _SendrShellNav({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const _items = [
    Icons.home_rounded,
    Icons.receipt_long_rounded,
    Icons.people_outline_rounded,
    Icons.person_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Container(
          width: 300,
          height: 66,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.dividerColor),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.10),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var index = 0; index < _items.length; index++)
                _SendrShellNavButton(
                  icon: _items[index],
                  isSelected: index == selectedIndex,
                  onTap: () => onDestinationSelected(index),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SendrShellNavButton extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SendrShellNavButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          shape: BoxShape.circle,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            splashColor: AppTheme.primaryColor.withValues(alpha: 0.20),
            highlightColor: AppTheme.primaryColor.withValues(alpha: 0.10),
            child: AnimatedScale(
              scale: isSelected ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                size: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
