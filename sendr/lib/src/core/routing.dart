import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../features/auth/auth_service.dart';
import '../core/theme/tokens.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/otp_verification_screen.dart';
import '../features/auth/create_pin_screen.dart';
import '../features/auth/pin_unlock_screen.dart';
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
import '../features/transfer/send_payment_screen.dart';
import '../features/transfer/send_review_screen.dart';
import '../features/transfer/send_confirm_screen.dart';
import '../features/transfer/send_processing_screen.dart';
import '../features/transfer/send_result_screen.dart';
import '../features/transfer/send_flow_controller.dart';
import '../features/recipients/recipient_select_screen.dart';
import '../features/recipients/add_recipient_screen.dart';
import '../features/history/history_screen.dart';
import '../features/recurring/recurring_transfer.dart';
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

part 'routing.g.dart';

/// Motion transition types for page-to-page navigation across Sendr.
enum SendrTransitionType {
  /// Vertical sheet motion.
  /// Opening a page slides it up from the bottom. Going back to the page you
  /// just left swipes downward (the open page dismisses down, or the page you
  /// return to enters from the top).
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
/// Tracks the screens the user has opened so a return to the page they just
/// left can swipe down instead of sliding up again.
class _SendrVisit {
  _SendrVisit(this.path, {required this.enterFromTop});

  final String path;
  bool enterFromTop;
}

class _SendrNavHistory {
  static final List<_SendrVisit> _stack = <_SendrVisit>[];

  static void reset() => _stack.clear();

  /// Whether [path] should enter from the top (a return to the page just left).
  ///
  /// Rebuilding the current page returns the decision already recorded for it.
  static bool resolve(String path) {
    if (_stack.isNotEmpty && _stack.last.path == path) {
      return _stack.last.enterFromTop;
    }
    if (_stack.length >= 2 && _stack[_stack.length - 2].path == path) {
      _stack.removeLast();
      _stack.last.enterFromTop = true;
      return true;
    }
    _stack.add(_SendrVisit(path, enterFromTop: false));
    return false;
  }

  /// Drops a route that was popped without a replacement page being built.
  static void onPopped(String? path) {
    if (path == null || path.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_stack.isNotEmpty && _stack.last.path == path) {
        _stack.removeLast();
      }
    });
  }
}

class _SendrNavObserver extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _SendrNavHistory.onPopped(route.settings.name);
  }
}

/// Vertical slide shared by every Sendr route.
///
/// Forward motion comes up from the bottom. Reverse motion always leaves
/// downward. Returning to the page you just left enters from the top so a
/// shell `go()` back still reads as a swipe down.
class _SendrVerticalSlide extends StatefulWidget {
  const _SendrVerticalSlide({
    required this.animation,
    required this.secondaryAnimation,
    required this.enterFromTop,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final bool enterFromTop;
  final Widget child;

  @override
  State<_SendrVerticalSlide> createState() => _SendrVerticalSlideState();
}

class _SendrVerticalSlideState extends State<_SendrVerticalSlide> {
  late CurvedAnimation _primary;
  late CurvedAnimation _secondary;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  void _bind() {
    _primary = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeInOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
    _secondary = CurvedAnimation(
      parent: widget.secondaryAnimation,
      curve: Curves.easeInOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant _SendrVerticalSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.secondaryAnimation != widget.secondaryAnimation) {
      _primary.dispose();
      _secondary.dispose();
      _bind();
    }
  }

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dismissDown = widget.animation.status == AnimationStatus.reverse;
    final enteringFromTop = widget.enterFromTop && !dismissDown;
    return AnimatedBuilder(
      animation: Listenable.merge([_primary, _secondary]),
      child: widget.child,
      builder: (context, child) {
        final t = _primary.value;
        // Forward: y = 1 → 0 (up from the bottom).
        // Back entrance: y = -1 → 0 (down from the top).
        // Dismiss: y = 0 → 1 (swipe down off the bottom), whichever way it entered.
        // Revealing the page underneath a pop keeps the same continuous
        // parallax track so reverse motion stays silky instead of jumping.
        final incoming = enteringFromTop ? Offset(0, t - 1) : Offset(0, 1 - t);
        final backgroundMotion = Offset(0, -0.08 * _secondary.value);
        return FractionalTranslation(
          translation: incoming + backgroundMotion,
          child: child,
        );
      },
    );
  }
}

CustomTransitionPage<T> buildSendrTransitionPage<T>({
  required GoRouterState state,
  required Widget child,
  SendrTransitionType transitionType = SendrTransitionType.slideUp,
}) {
  final enterFromTop = transitionType == SendrTransitionType.slideUp &&
      _SendrNavHistory.resolve(state.uri.path);

  return CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.uri.path,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    reverseTransitionDuration: const Duration(milliseconds: 500),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      switch (transitionType) {
        case SendrTransitionType.slideUp:
          return _SendrVerticalSlide(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            enterFromTop: enterFromTop,
            child: child,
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
  _SendrNavHistory.reset();

  return GoRouter(
    initialLocation: '/welcome',
    observers: [_SendrNavObserver()],
    redirect: (context, state) {
      // Read through the container, not `ref`: the redirect can fire
      // while this provider is mid-rebuild (e.g. right after login
      // mutates auth state), and `ref.read` asserts in that window.
      final container = ProviderScope.containerOf(context);
      return redirectForAuthState(
        authState,
        state.uri.path,
        flow: container.read(sendFlowControllerProvider),
      );
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return Scaffold(
            extendBody: true,
            body: child,
            bottomNavigationBar: SendrShellNav(
              selectedIndex: _calculateSelectedIndex(state.uri.path),
              onDestinationSelected: (index) => _onItemTapped(index, context),
            ),
          );
        },
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => buildSendrTransitionPage(
              state: state,
              child: const HomeDashboardScreen(),
              transitionType: SendrTransitionType.slideUp,
            ),
          ),
          GoRoute(
            path: '/send',
            pageBuilder: (context, state) => buildSendrTransitionPage(
              state: state,
              child: const AmountEntryScreen(),
              transitionType: SendrTransitionType.slideUp,
            ),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (context, state) => buildSendrTransitionPage(
              state: state,
              child: const HistoryScreen(),
              transitionType: SendrTransitionType.slideUp,
            ),
          ),
          GoRoute(
            path: '/recipients',
            pageBuilder: (context, state) => buildSendrTransitionPage(
              state: state,
              child: const RecipientSelectScreen(),
              transitionType: SendrTransitionType.slideUp,
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => buildSendrTransitionPage(
              state: state,
              child: const ProfileScreen(),
              transitionType: SendrTransitionType.slideUp,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const WelcomeScreen(),
          transitionType: SendrTransitionType.slideUp,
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
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc-status',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycScreen(),
          transitionType: SendrTransitionType.slideUp,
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
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/preferences',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AppPreferencesScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/support',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const HelpSupportScreen(),
          transitionType: SendrTransitionType.slideUp,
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
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/create-pin',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CreatePinScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: LoginScreen(
            initialEmail: state.uri.queryParameters['email'],
          ),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: ForgotPasswordScreen(
            initialEmail: state.uri.queryParameters['email'],
          ),
          transitionType: SendrTransitionType.slideRight,
        ),
      ),
      GoRoute(
        path: '/unlock-pin',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PinUnlockScreen(),
          transitionType: SendrTransitionType.fadeScale,
        ),
      ),
      GoRoute(
        path: '/kyc',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycFlowScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc-flow',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycFlowScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/recipient',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const RecipientSelectScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/recipient/add',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AddRecipientScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/payment',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SendPaymentScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/review',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SendReviewScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/confirm',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SendConfirmScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/processing/:id',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: SendProcessingScreen(
            transferId: state.pathParameters['id']!,
          ),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/send/result/:id',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: SendResultScreen(
            transferId: state.pathParameters['id']!,
            failed: state.uri.queryParameters['failed'] == '1',
          ),
          transitionType: SendrTransitionType.slideUp,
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
        path: '/setup-recurring',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: SetupRecurringScreen(
            existingTransfer: state.extra as RecurringTransfer?,
          ),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/recurring',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const RecurringListScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/funding',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const FundingScreen(),
          transitionType: SendrTransitionType.slideUp,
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
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const NotificationsScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/limits',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const LimitsScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/billing',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const BillingScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/audit-log',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const AuditLogScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/referral',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const ReferralScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/country',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CountryScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/otp',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const OtpVerificationScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/pin',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const CreatePinScreen(),
          transitionType: SendrTransitionType.slideUp,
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
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/details/address',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PersonalDetailsScreen(step: 2),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/onboarding/details/confirm',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const PersonalDetailsScreen(step: 3),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc/document',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const DocumentSelectScreen(),
          transitionType: SendrTransitionType.slideUp,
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
            transitionType: SendrTransitionType.slideUp,
          );
        },
      ),
      GoRoute(
        path: '/kyc/selfie',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const SelfieScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc/review',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const ReviewScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc/uploading',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const UploadingScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc/pending',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycPendingScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/kyc/result',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: const KycResultScreen(),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
      GoRoute(
        path: '/transfer-detail/:id',
        pageBuilder: (context, state) => buildSendrTransitionPage(
          state: state,
          child: TransferDetailScreen(
            transferId: state.pathParameters['id']!,
          ),
          transitionType: SendrTransitionType.slideUp,
        ),
      ),
    ],
  );
}

String? redirectForAuthState(
  AuthState authState,
  String path, {
  SendFlowState? flow,
}) {
  const publicAuthRoutes = [
    '/welcome',
    '/signup',
    '/login',
    '/forgot-password',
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

  if (!authState.isOtpVerified) {
    // Country selection happens before OTP in the signup flow.
    const preOtp = ['/onboarding/country'];
    return otpPaths.contains(path) || preOtp.contains(path) ? null : '/otp';
  }

  if (authState.isLocked) {
    return path == '/unlock-pin' ? null : '/unlock-pin';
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

  // Send-flow step guards: each step requires the previous step's data.
  // Processing/result are intentionally unguarded — after an app restart
  // the flow state is empty but the transfer must still be viewable.
  final sendRedirect = _sendFlowRedirect(path, flow);
  if (sendRedirect != null) return sendRedirect;

  if (isPublicAuthRoute ||
      isKycPath(path) ||
      pinPaths.contains(path) ||
      path == '/unlock-pin') {
    return '/';
  }
  return null;
}

/// Redirect target when a send-flow step is missing its prerequisites,
/// or null when the step may proceed.
String? _sendFlowRedirect(String path, SendFlowState? flow) {
  const needsAmount = [
    '/send/recipient',
    '/send/recipient/add',
    '/send/payment',
    '/send/review',
    '/send/confirm',
  ];
  const needsRecipient = ['/send/payment', '/send/review', '/send/confirm'];
  const needsPayment = ['/send/review', '/send/confirm'];
  if (!needsAmount.contains(path)) return null;
  if (flow?.quote == null || flow?.sendAmount == null) return '/send';
  if (needsRecipient.contains(path) && flow?.recipient == null) {
    return '/send/recipient';
  }
  if (needsPayment.contains(path) && flow?.paymentMethod == null) {
    return '/send/payment';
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

/// Floating bottom pill navigation bar styled to match Sendr's warm brown hero palette.
class SendrShellNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const SendrShellNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const _items = [
    Icons.home_rounded,
    Icons.receipt_long_rounded,
    Icons.people_outline_rounded,
    Icons.person_outline_rounded,
  ];

  static const _buttonSize = 44.0;
  static const _slideDuration = Duration(milliseconds: 340);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Container(
          width: 256,
          height: 60,
          margin: const EdgeInsets.only(bottom: AppSpace.lg),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.ten),
          decoration: BoxDecoration(
            color: AppColors.navPillBg,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.warmMid,
                AppColors.warmTransition,
                AppColors.warmDeep,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: AppColors.textOnDark.withValues(alpha: 0.32),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.warmDeep.withValues(alpha: 0.34),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gap = (constraints.maxWidth - _buttonSize * _items.length) /
                  (_items.length - 1);
              final indicatorLeft =
                  selectedIndex.clamp(0, _items.length - 1) * (_buttonSize + gap);
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  AnimatedPositioned(
                    duration: _slideDuration,
                    curve: Curves.easeInOutCubic,
                    left: indicatorLeft,
                    top: (constraints.maxHeight - _buttonSize) / 2,
                    width: _buttonSize,
                    height: _buttonSize,
                    child: IgnorePointer(
                      child: AnimatedContainer(
                        duration: _slideDuration,
                        curve: Curves.easeInOutCubic,
                        decoration: BoxDecoration(
                          color: AppColors.textOnDark,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textOnDark.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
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
                ],
              );
            },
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
      width: SendrShellNav._buttonSize,
      height: SendrShellNav._buttonSize,
      child: Material(
        color: AppColors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          splashColor: AppColors.textOnDark.withValues(alpha: 0.22),
          highlightColor: AppColors.textOnDark.withValues(alpha: 0.12),
          child: AnimatedScale(
            scale: isSelected ? 1.08 : 1.0,
            duration: SendrShellNav._slideDuration,
            curve: Curves.easeOutBack,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: isSelected ? 1 : 0),
              duration: SendrShellNav._slideDuration,
              curve: Curves.easeInOutCubic,
              builder: (context, t, _) {
                return Icon(
                  icon,
                  color: Color.lerp(
                    AppColors.textOnDark.withValues(alpha: 0.82),
                    AppColors.warmDeep,
                    t,
                  ),
                  size: 22,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
