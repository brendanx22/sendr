import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../features/auth/auth_service.dart';
import '../core/theme/tokens.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_verification_screen.dart';
import '../features/auth/create_pin_screen.dart';
import '../features/onboarding/presentation/country_screen.dart';
import '../features/onboarding/presentation/biometric_screen.dart';
import '../features/onboarding/presentation/personal_details_screen.dart';
import '../features/kyc/presentation/document_select_screen.dart';
import '../features/kyc/presentation/capture_screen.dart';
import '../features/kyc/presentation/selfie_screen.dart';
import '../features/kyc/presentation/review_screen.dart';
import '../features/kyc/presentation/uploading_screen.dart';
import '../features/kyc/presentation/kyc_pending_screen.dart';
import '../features/kyc/presentation/kyc_result_screen.dart';
import '../features/kyc/data/kyc_service.dart' show DocSide;
import '../features/auth/kyc_flow_screen.dart';
import '../features/auth/kyc_screen.dart';
import '../features/home/home_dashboard_screen.dart';
import '../features/transfer/amount_entry_screen.dart';
import '../features/transfer/confirmation_screen.dart';
import '../features/transfer/transfer_success_screen.dart';
import '../features/recipients/recipient_select_screen.dart';
import '../features/recipients/add_recipient_screen.dart';
import '../features/recipients/edit_recipient_screen.dart';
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
import '../features/profile/demo_feature_screens.dart';
import '../features/history/transfer_detail_screen.dart';
import '../features/history/transaction.dart';
import '../features/transfer/transfer_flow_screens.dart';
import '../shared/widgets/app_widgets.dart';
import '../core/config/demo_flags.dart';

part 'routing.g.dart';

/// Motion transition types for page-to-page navigation across Sendr.
enum SendrTransitionType {
  /// Vertical slide-up sheet with scale and fade.
  /// Used for main modal/entrance views (e.g. Welcome -> Login, Welcome -> Signup).
  slideUp,

  /// Lateral slide with depth scaling and fade.
  /// Used for sequential flows (e.g. Login -> Signup, Signup -> OTP, KYC).
  slideRight,

  /// Soft cinematic cross-fade with gentle scale.
  /// Used for Welcome, status, and completion screens.
  fadeScale,
}

/// Pure GPU hardware-accelerated page transitions.
/// Avoids expensive offscreen render buffers (no nested Scale/Fade on full screens)
/// to ensure a locked 60/120 FPS silky-smooth response.
CustomTransitionPage<T> buildSendrTransitionPage<T>({
  required GoRouterState state,
  required Widget child,
  SendrTransitionType transitionType = SendrTransitionType.slideUp,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    reverseTransitionDuration: const Duration(milliseconds: 500),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      switch (transitionType) {
        case SendrTransitionType.slideUp:
          // Silky smooth vertical bottom sheet entrance: slides up from bottom (100%)
          final primaryAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );
          final secondaryAnim = CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );

          return SlideTransition(
            // Outgoing screen moves up slightly with parallax (-8%)
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(0.0, -0.08),
            ).animate(secondaryAnim),
            child: SlideTransition(
              // Incoming screen enters smoothly from bottom (100% of height)
              position: Tween<Offset>(
                begin: const Offset(0.0, 1.0),
                end: Offset.zero,
              ).animate(primaryAnimation),
              child: child,
            ),
          );

        case SendrTransitionType.slideRight:
          // Silky smooth horizontal entrance with parallax (iOS / Material style)
          final primaryAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );
          final secondaryAnim = CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );

          return SlideTransition(
            // Outgoing screen moves left (-20%) with parallax
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.20, 0.0),
            ).animate(secondaryAnim),
            child: SlideTransition(
              // Incoming screen enters from right
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(primaryAnimation),
              child: child,
            ),
          );

        case SendrTransitionType.fadeScale:
          final primaryAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );
          final secondaryAnim = CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeInOutCubic,
            reverseCurve: Curves.easeInOutCubic,
          );

          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(0.0, -0.06),
            ).animate(secondaryAnim),
            child: FadeTransition(
              opacity: primaryAnimation,
              child: child,
            ),
          );
      }
    },
  );
}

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
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: const Cubic(0.16, 1.0, 0.3, 1.0),
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: const Interval(0.15, 1.0, curve: Curves.easeOut),
                  ),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.03, 0.0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                      ),
                    ),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey(state.uri.path),
                child: child,
              ),
            ),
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
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const WelcomeScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/intro',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const IntroCarouselScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/account-created',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AccountCreatedScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/kyc-status',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/edit-profile',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const EditProfileScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/notification-preferences',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const NotificationPreferencesScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/preferences',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AppPreferencesScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/support',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const HelpSupportScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/terms',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PolicyScreen(type: 'terms'),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/privacy',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PolicyScreen(type: 'privacy'),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/offline',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const OfflineScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/signup',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SignupScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/otp',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const OtpVerificationScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/create-pin',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CreatePinScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const LoginScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycFlowScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/kyc-flow',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycFlowScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/select-recipient',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const RecipientSelectScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/add-recipient',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AddRecipientScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/edit-recipient',
        pageBuilder: (context, state) {
          final recipient = state.extra as Recipient?;
          return buildSendrTransitionPage(
            state: state,
            child: recipient == null
                ? const _RouteError(message: 'No recipient selected')
                : EditRecipientScreen(recipient: recipient),
            transitionType: SendrTransitionType.slideUp,
          );
        },
      ),
      GoRoute(
        path: '/payment-method',
        pageBuilder: (context, state) {
          final recipient = state.extra as Recipient?;
          final amount =
              double.tryParse(state.uri.queryParameters['amount'] ?? '0') ?? 0;
          return buildSendrTransitionPage(
            state: state,
            child: recipient == null
                ? const _RouteError(message: 'No recipient selected')
                : PaymentMethodScreen(recipient: recipient, amountUsd: amount),
            transitionType: SendrTransitionType.slideRight,
          );
        },
      ),
      GoRoute(
        path: '/confirm',
        pageBuilder: (context, state) {
          final recipient = state.extra as Recipient?;
          final amount =
              double.tryParse(state.uri.queryParameters['amount'] ?? '0') ?? 0;
          if (recipient == null) {
            return buildSendrTransitionPage(
              state: state,
              child: const Scaffold(
                body: Center(child: Text('Error: No recipient selected')),
              ),
              transitionType: SendrTransitionType.slideRight,
            );
          }
          final method = state.uri.queryParameters['method'] ?? 'Bank transfer';
          return buildSendrTransitionPage(
            state: state,
            child: ConfirmationScreen(
              recipient: recipient,
              amountUsd: amount,
              paymentMethod: method,
            ),
            transitionType: SendrTransitionType.slideRight,
          );
        },
      ),
      GoRoute(
        path: '/transfer-processing',
        pageBuilder: (context, state) {
          final payload = state.extra as Map<String, dynamic>?;
          final recipient = payload?['recipient'] as Recipient?;
          final transaction = payload?['transaction'] as Transaction?;
          return buildSendrTransitionPage(
            state: state,
            child: recipient == null || transaction == null
                ? const _RouteError(message: 'Missing transfer information')
                : TransferProcessingScreen(
                    recipient: recipient,
                    transaction: transaction,
                  ),
            transitionType: SendrTransitionType.fadeScale,
          );
        },
      ),
      GoRoute(
        path: '/transfer-failed',
        pageBuilder: (context, state) {
          final transaction = state.extra as Transaction?;
          return buildSendrTransitionPage(
            state: state,
            child: transaction == null
                ? const _RouteError(message: 'No transfer information')
                : TransferFailedScreen(transaction: transaction),
            transitionType: SendrTransitionType.fadeScale,
          );
        },
      ),
      GoRoute(
        path: '/receipt',
        pageBuilder: (context, state) {
          final transaction = state.extra as Transaction?;
          return buildSendrTransitionPage(
            state: state,
            child: transaction == null
                ? const _RouteError(message: 'No receipt information')
                : ReceiptScreen(transaction: transaction),
            transitionType: SendrTransitionType.slideUp,
          );
        },
      ),
      GoRoute(
        path: '/setup-recurring',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SetupRecurringScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/transfer-success',
        pageBuilder: (context, state) {
          final payload = state.extra as Map<String, dynamic>?;
          final recipient = payload?['recipient'] as Recipient?;
          final transaction = payload?['transaction'] as Transaction?;
          if (recipient == null || transaction == null) {
            return buildSendrTransitionPage(
              state: state,
              child: const Scaffold(
                body: Center(child: Text('Error: Missing transfer data')),
              ),
              transitionType: SendrTransitionType.fadeScale,
            );
          }
          return buildSendrTransitionPage(
            state: state,
            child: TransferSuccessScreen(
              recipient: recipient,
              transaction: transaction,
            ),
            transitionType: SendrTransitionType.fadeScale,
          );
        },
      ),
      GoRoute(
        path: '/recurring',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const RecurringListScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/funding',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const FundingScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/add-bank',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AddBankScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/add-card',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AddCardScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/two-factor',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const TwoFactorAuthScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const NotificationsScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/limits',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const LimitsScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/billing',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const BillingScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/audit-log',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AuditLogScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/referral',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const ReferralScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/country',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CountryScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/otp',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const OtpVerificationScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/pin',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CreatePinScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/biometric',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const BiometricScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/details/identity',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PersonalDetailsScreen(step: 1),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/details/address',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PersonalDetailsScreen(step: 2),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/onboarding/details/confirm',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PersonalDetailsScreen(step: 3),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/kyc/document',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const DocumentSelectScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/kyc/capture/:side',
        pageBuilder: (context, state) {
          final side = state.pathParameters['side'] == 'back'
              ? DocSide.back
              : DocSide.front;
          return buildSendrTransitionPage(
            state: state,
            child: CaptureScreen(side: side),
            transitionType: SendrTransitionType.fadeScale,
          );
        },
      ),
      GoRoute(
        path: '/kyc/selfie',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SelfieScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/kyc/review',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const ReviewScreen(),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/kyc/uploading',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const UploadingScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/kyc/pending',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycPendingScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/kyc/result',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycResultScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: '/debug/routes',
          pageBuilder: (context, state) => buildSendrTransitionPage(
            state: state,
            child: const _DebugRoutesScreen(),
            transitionType: SendrTransitionType.slideUp,
          ),
        ),
      GoRoute(
        path: '/transfer-detail',
        pageBuilder: (context, state) {
          final transaction = state.extra as Transaction?;
          if (transaction == null) {
            return buildSendrTransitionPage(
              state: state,
              child: const Scaffold(
                body: Center(child: Text('Error: No transaction data')),
              ),
              transitionType: SendrTransitionType.slideUp,
            );
          }
          return buildSendrTransitionPage(
            state: state,
            child: TransferDetailScreen(transaction: transaction),
            transitionType: SendrTransitionType.slideUp,
          );
        },
      ),
    ],
  );
}

class _RouteError extends StatelessWidget {
  final String message;

  const _RouteError({required this.message});

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(message)));
}

String? redirectForAuthState(AuthState authState, String path) {
  const publicAuthRoutes = [
    '/welcome',
    '/signup',
    '/login',
    '/intro',
    '/terms',
    '/privacy',
  ];
  const otpPaths = ['/otp', '/onboarding/otp'];
  const pinPaths = ['/create-pin', '/onboarding/pin'];
  const detailsPaths = [
    '/onboarding/details/identity',
    '/onboarding/details/address',
    '/onboarding/details/confirm',
  ];
  bool isKycPath(String p) =>
      p == '/kyc' || p == '/kyc-status' || p.startsWith('/kyc/');

  final isPublicAuthRoute = publicAuthRoutes.contains(path);

  if (!authState.isAuthenticated) {
    return isPublicAuthRoute ? null : '/welcome';
  }

  // Debug route list is reachable from any authenticated state.
  if (path == '/debug/routes') return null;

  if (!authState.isOtpVerified) {
    // Country selection happens before OTP in the signup flow.
    const preOtp = ['/onboarding/country'];
    return otpPaths.contains(path) || preOtp.contains(path) ? null : '/otp';
  }

  // OTP verified — enforce step order: PIN → biometric → details → KYC.
  if (otpPaths.contains(path)) {
    if (authState.kycStatus == KycStatus.approved) return '/';
    if (!authState.pinConfigured) return '/create-pin';
    if (!authState.biometricCompleted) return '/onboarding/biometric';
    if (!authState.detailsCompleted) return '/onboarding/details/identity';
    return '/kyc/document';
  }

  if (!authState.pinConfigured) {
    return pinPaths.contains(path) ? null : '/create-pin';
  }

  if (!authState.biometricCompleted) {
    const allowed = [...pinPaths, '/onboarding/biometric'];
    return allowed.contains(path) ? null : '/onboarding/biometric';
  }

  if (!authState.detailsCompleted) {
    return detailsPaths.contains(path) ? null : '/onboarding/details/identity';
  }

  // Details complete — KYC phase.
  if (authState.kycStatus == KycStatus.notStarted) {
    return isKycPath(path) ? null : '/kyc/document';
  }
  if (authState.kycStatus == KycStatus.pending) {
    // Pending users can explore the app tabs; sending stays gated by KYC
    // status in the transfer flow.
    const allowed = [
      '/kyc-status',
      '/kyc/pending',
      '/kyc/result',
      '/',
      '/send',
      '/history',
      '/recipients',
      '/profile',
    ];
    return allowed.contains(path) ? null : '/kyc-status';
  }
  if (authState.kycStatus == KycStatus.rejected ||
      authState.kycStatus == KycStatus.needsMoreInfo) {
    return isKycPath(path) ? null : '/kyc-status';
  }

  if (isPublicAuthRoute || isKycPath(path) || pinPaths.contains(path)) {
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
          margin: const EdgeInsets.only(bottom: AppSpace.lg),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.10),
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
          color: isSelected ? AppColors.primary : AppColors.transparent,
          shape: BoxShape.circle,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: AppColors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            splashColor: AppColors.primary.withValues(alpha: 0.20),
            highlightColor: AppColors.primary.withValues(alpha: 0.10),
            child: AnimatedScale(
              scale: isSelected ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(
                icon,
                color: isSelected ? AppColors.card : AppColors.textSecondary,
                size: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Debug-only screen listing every route for manual flow testing.
class _DebugRoutesScreen extends ConsumerWidget {
  const _DebugRoutesScreen();

  static const _routes = [
    '/welcome',
    '/signup',
    '/login',
    '/otp',
    '/onboarding/country',
    '/onboarding/otp',
    '/create-pin',
    '/onboarding/pin',
    '/onboarding/biometric',
    '/onboarding/details/identity',
    '/onboarding/details/address',
    '/onboarding/details/confirm',
    '/kyc',
    '/kyc-status',
    '/kyc/document',
    '/kyc/capture/front',
    '/kyc/capture/back',
    '/kyc/selfie',
    '/kyc/review',
    '/kyc/uploading',
    '/kyc/pending',
    '/kyc/result',
    '/account-created',
    '/',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captureFails = ref.watch(simulateCaptureFailuresProvider);
    final uploadFails = ref.watch(simulateUploadFailuresProvider);
    final allCountries = ref.watch(allCountriesSelectableProvider);

    return AppScaffold(
      title: 'Debug routes',
      scrollable: true,
      body: Column(
        children: [
          for (final route in _routes)
            ListTile(
              title: Text(route),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go(route),
            ),
          const Divider(height: AppSpace.xxl),
          SwitchListTile(
            title: const Text('Fail capture quality checks'),
            subtitle: const Text('Random retake prompts (~80%)'),
            value: captureFails,
            onChanged: (v) =>
                ref.read(simulateCaptureFailuresProvider.notifier).state = v,
          ),
          SwitchListTile(
            title: const Text('Fail document uploads'),
            subtitle: const Text('Random upload errors (~25%)'),
            value: uploadFails,
            onChanged: (v) =>
                ref.read(simulateUploadFailuresProvider.notifier).state = v,
          ),
          SwitchListTile(
            title: const Text('All countries selectable'),
            subtitle: const Text('Unlock coming-soon corridors'),
            value: allCountries,
            onChanged: (v) =>
                ref.read(allCountriesSelectableProvider.notifier).state = v,
          ),
        ],
      ),
    );
  }
}
