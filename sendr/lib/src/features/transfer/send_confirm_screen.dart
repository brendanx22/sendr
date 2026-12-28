import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../../shared/widgets/onboarding_widgets.dart';
import '../auth/auth_service.dart';
import '../onboarding/data/onboarding_services.dart';
import '../wallet/wallet_balance_service.dart';
import 'data/payment_service.dart';
import 'data/transfer_models.dart';
import 'data/transfer_service.dart';
import 'send_flow_controller.dart';

/// Security step: biometric if enabled, otherwise the 6-digit PIN via
/// [PinService] (with its 5-attempt lockout). On success the payment is
/// charged and the transfer created, then we jump straight to Processing —
/// Back can never return here.
class SendConfirmScreen extends ConsumerStatefulWidget {
  const SendConfirmScreen({super.key});

  @override
  ConsumerState<SendConfirmScreen> createState() => _SendConfirmScreenState();
}

class _SendConfirmScreenState extends ConsumerState<SendConfirmScreen> {
  static const _pinLength = 6;

  String _pin = '';
  bool _hasError = false;
  String? _errorMessage;
  bool _locked = false;
  Duration _lockRemaining = Duration.zero;
  Timer? _lockTicker;
  bool _submitting = false;
  String? _failureMessage;
  TransferErrorKind? _failureKind;

  @override
  void initState() {
    super.initState();
    // If biometrics are enabled, prompt once on entry.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _lockTicker?.cancel();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final auth = ref.read(authServiceProvider);
    if (!auth.biometricCompleted) return;
    final ok = await ref
        .read(biometricServiceProvider)
        .authenticate('Confirm your transfer');
    if (ok && mounted) {
      _onVerified();
    }
    // Failure/cancel simply falls back to the PIN pad — no error shown.
  }

  void _onDigit(String d) {
    if (_submitting || _locked || _pin.length >= _pinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _hasError = false;
      _errorMessage = null;
    });
    if (_pin.length == _pinLength) {
      _verify();
    }
  }

  void _onBackspace() {
    if (_submitting || _locked || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _verify() async {
    final pinService = ref.read(pinServiceProvider);
    final ok = await pinService.verifyPin(_pin);
    if (!mounted) return;
    if (ok) {
      if (_pin.length == _pinLength) {
        ref.read(verifiedSendPinProvider.notifier).state = _pin;
      }
      _onVerified();
      return;
    }
    final lock = pinService.lockRemaining;
    setState(() {
      _pin = '';
      _hasError = true;
      if (lock != null) {
        _locked = true;
        _lockRemaining = lock;
        _startLockTicker();
      } else {
        _errorMessage = 'Incorrect PIN. Try again.';
      }
    });
  }

  void _startLockTicker() {
    _lockTicker?.cancel();
    _lockTicker = Timer.periodic(const Duration(seconds: 1), (t) {
      final remaining = ref.read(pinServiceProvider).lockRemaining;
      if (remaining == null || remaining.isNegative) {
        t.cancel();
        if (mounted) {
          setState(() {
            _locked = false;
            _lockRemaining = Duration.zero;
            _hasError = false;
            _errorMessage = null;
          });
        }
      } else if (mounted) {
        setState(() => _lockRemaining = remaining);
      }
    });
  }

  String get _lockLabel {
    final m = _lockRemaining.inMinutes;
    final s = (_lockRemaining.inSeconds % 60).toString().padLeft(2, '0');
    return 'PIN locked. Try again in $m:$s';
  }

  Future<void> _onVerified() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final corridor = ref.read(corridorProvider);
    final flow = ref.read(sendFlowControllerProvider);
    final quote = flow?.quote;
    final method = flow?.paymentMethod;
    if (corridor == null || quote == null || method == null) {
      setState(() => _submitting = false);
      return;
    }

    try {
      // Charge/debit first — a decline or insufficient balance must not create
      // a transfer. Both are idempotent on `key`.
      final key = ref
          .read(sendFlowControllerProvider.notifier)
          .ensureIdempotencyKey();
      if (method.kind == PaymentMethodKind.wallet) {
        ref
            .read(walletBalanceProvider.notifier)
            .debit(quote.totalToPay, idempotencyKey: key);
      }
      await ref
          .read(paymentServiceProvider)
          .charge(quote: quote, method: method, idempotencyKey: key);

      final transfer = await ref
          .read(sendFlowControllerProvider.notifier)
          .submit(corridor);
      unawaited(ref.read(walletBalanceProvider.notifier).syncFromBackend());
      if (!mounted) return;
      // go(), not push(): Processing/Result own the back stack from here.
      context.go('/send/processing/${transfer.id}');
    } on TransferException catch (e) {
      unawaited(ref.read(walletBalanceProvider.notifier).syncFromBackend());
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _failureKind = e.kind;
        _failureMessage = e.message;
        _pin = '';
      });
    } catch (_) {
      unawaited(ref.read(walletBalanceProvider.notifier).syncFromBackend());
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _failureKind = TransferErrorKind.networkError;
        _failureMessage = 'Something went wrong. Please try again.';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(sendFlowControllerProvider);
    final quote = flow?.quote;
    final pinConfigured = ref.watch(authServiceProvider).pinConfigured;

    if (quote == null) {
      return const AppScaffold(
        title: AppStrings.sendConfirmTitle,
        body: Center(child: Text('Nothing to confirm.')),
      );
    }

    // No PIN configured (e.g. jumped via debug routes): verify is a no-op.
    final needsPin = pinConfigured;

    return AppScaffold(
      title: AppStrings.sendConfirmTitle,
      scrollable: true,
      heroContent: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              quote.totalToPay.formatSymbol(),
              style: const TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f34,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'to ${flow!.recipient?.displayName ?? 'recipient'}',
            style: const TextStyle(
              color: AppColors.textOnDarkMuted,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: AppSpace.md),
          if (_failureMessage != null) ...[
            _FailureNote(
              message: _failureMessage!,
              kind: _failureKind,
              onChangeMethod: () => context.go('/send/payment'),
              onRetry: _onVerified,
            ),
            const SizedBox(height: AppSpace.xl),
          ],
          if (_locked)
            Text(
              _lockLabel,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (_errorMessage != null)
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            Text(
              needsPin ? 'Enter your PIN to confirm' : 'Confirm transfer',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          const SizedBox(height: AppSpace.xl),
          if (_submitting)
            const Center(child: CircularProgressIndicator())
          else if (!needsPin)
            AppButton(
              label: AppStrings.sendConfirmButton(quote.totalToPay.format()),
              onPressed: _onVerified,
            )
          else ...[
            _ShakeOnError(
              trigger: _hasError,
              child: PinDots(
                length: _pinLength,
                filled: _pin.length,
                hasError: _hasError,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            if (!_locked)
              PinKeypad(onDigit: _onDigit, onBackspace: _onBackspace),
            const SizedBox(height: AppSpace.xl),
            if (!_locked)
              TextButton(
                onPressed: () => context.go('/send/review'),
                child: const Text('Cancel'),
              ),
          ],
        ],
      ),
    );
  }
}

class _FailureNote extends StatelessWidget {
  final String message;
  final TransferErrorKind? kind;
  final VoidCallback onChangeMethod;
  final VoidCallback onRetry;

  const _FailureNote({
    required this.message,
    required this.kind,
    required this.onChangeMethod,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: const TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Try again',
                  variant: AppButtonVariant.outline,
                  onPressed: onRetry,
                ),
              ),
              if (kind == TransferErrorKind.cardDeclined ||
                  kind == TransferErrorKind.insufficientBalance) ...[
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppButton(
                    label: 'Change method',
                    onPressed: onChangeMethod,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Horizontal shake driven by [trigger] going false -> true.
class _ShakeOnError extends StatefulWidget {
  final bool trigger;
  final Widget child;

  const _ShakeOnError({required this.trigger, required this.child});

  @override
  State<_ShakeOnError> createState() => _ShakeOnErrorState();
}

class _ShakeOnErrorState extends State<_ShakeOnError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_ShakeOnError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final dx = math.sin(t * math.pi * 6) * (1 - t) * 14;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
