import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../onboarding/data/onboarding_services.dart';
import 'auth_service.dart';

/// OTP verification. Correct mock code is `123456` (see MockAuthService).
/// Auto-submits on the 6th digit; wrong codes count toward a 5-attempt
/// lockout, codes expire after 2 minutes, resend has a 30s cooldown and a
/// 5-resend session cap.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  bool _isVerifying = false;
  bool _isResending = false;
  bool _expired = false;
  bool _locked = false;
  String? _error;
  int _resendCountdown = 30;
  int _resendsUsed = 0;
  Timer? _ticker;
  late final AnimationController _shakeController;

  static const _maxResends = 5;

  String get _phone {
    final auth = ref.read(authServiceProvider);
    return auth.phone?.isNotEmpty == true ? auth.phone! : (auth.email ?? '');
  }

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _startResendCountdown();
    _otpController.addListener(_onOtpChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _otpFocusNode.requestFocus();
      // Start a fresh OTP session for this screen.
      ref.read(authApiProvider).sendOtp(_phone);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _shakeController.dispose();
    _otpController.removeListener(_onOtpChanged);
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _onOtpChanged() {
    if (_error != null || _expired) {
      setState(() {
        _error = null;
        _expired = false;
      });
    }
    if (_otpController.text.length == 6 && !_isVerifying && !_locked) {
      _verify();
    }
  }

  void _startResendCountdown() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_resendCountdown > 0) _resendCountdown--;
        if (_locked && _resendCountdown == 0) _locked = false;
      });
    });
  }

  Future<void> _verify() async {
    final code = _otpController.text;
    if (!Validators.isValidOtp(code)) return;
    setState(() => _isVerifying = true);
    try {
      await ref.read(authApiProvider).verifyOtp(_phone, code);
      if (!mounted) return;
      ref.read(authServiceProvider.notifier).markOtpVerified();
      // Router redirect takes it from here (PIN → biometric → details).
    } on OtpExpired {
      if (mounted) {
        setState(() {
          _expired = true;
          _isVerifying = false;
          _otpController.clear();
        });
      }
    } on OtpLocked catch (e) {
      if (mounted) {
        setState(() {
          _locked = true;
          _isVerifying = false;
          _otpController.clear();
          _resendCountdown = e.retryAfter.inSeconds.clamp(1, 60);
          _error = AppStrings.otpLocked;
        });
        _startResendCountdown();
      }
    } on OtpInvalid catch (e) {
      if (mounted) {
        _shakeController.forward(from: 0);
        setState(() {
          _isVerifying = false;
          _error =
              '${AppStrings.otpWrongCode} ${AppStrings.otpAttemptsLeft(e.attemptsLeft)}';
          _otpController.clear();
        });
        _otpFocusNode.requestFocus();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _error = 'Something went wrong. Check your connection and retry.';
          _otpController.clear();
        });
      }
    }
  }

  Future<void> _resend() async {
    if (_resendCountdown > 0 || _isResending) return;
    if (_resendsUsed >= _maxResends) {
      setState(() => _error = AppStrings.otpTooManyResends);
      return;
    }
    setState(() {
      _isResending = true;
      _error = null;
      _expired = false;
    });
    try {
      await ref.read(authApiProvider).resendOtp(_phone);
      if (!mounted) return;
      setState(() {
        _resendsUsed++;
        _resendCountdown = 30;
        _otpController.clear();
      });
      _startResendCountdown();
      _otpFocusNode.requestFocus();
    } on OtpLocked catch (e) {
      if (mounted) {
        setState(() {
          _resendCountdown = e.retryAfter.inSeconds.clamp(1, 60);
          _error = AppStrings.otpTooManyResends;
        });
        _startResendCountdown();
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not resend. Try again.');
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  void _editNumber() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final masked = Validators.maskPhone(_phone);
    final canResend =
        _resendCountdown == 0 && _resendsUsed < _maxResends && !_locked;

    return Scaffold(
      backgroundColor: AppColors.warmBase,
      body: SizedBox.expand(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.warmTop,
                AppColors.warmMid,
                AppColors.warmTransition,
                AppColors.warmDeep,
                AppColors.warmBase,
              ],
              stops: [0.0, 0.28, 0.55, 0.80, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, -0.85),
                      radius: 1.35,
                      colors: [
                        AppColors.warmHighlight.withValues(alpha: 0.42),
                        AppColors.warmAura.withValues(alpha: 0.25),
                        AppColors.warmGlow.withValues(alpha: 0.10),
                        AppColors.warmOuter.withValues(alpha: 0.03),
                        AppColors.transparent,
                      ],
                      stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.xxl,
                    vertical: AppSpace.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.textOnDark.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.textOnDark.withValues(
                                alpha: 0.12,
                              ),
                            ),
                          ),
                          child: InkWell(
                            onTap: _editNumber,
                            customBorder: const CircleBorder(),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.textOnDarkSoft,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxxl),
                      Text(
                        AppStrings.otpTitle,
                        style: const TextStyle(
                          color: AppColors.textOnDarkSoft,
                          fontSize: AppFontSize.f32,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${AppStrings.otpSentTo(masked)}  ',
                              style: const TextStyle(
                                color: AppColors.textOnDarkDim,
                                fontSize: AppFontSize.f14,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _editNumber,
                            child: const Text(
                              AppStrings.otpEditNumber,
                              style: TextStyle(
                                color: AppColors.textOnDarkSoft,
                                fontSize: AppFontSize.f14,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.thirtysix),
                      AnimatedBuilder(
                        animation: _shakeController,
                        builder: (context, child) {
                          final t = _shakeController.value;
                          final dx = t < 0.2
                              ? -8 * (t / 0.2)
                              : t < 0.4
                              ? 8 * ((t - 0.2) / 0.2)
                              : t < 0.6
                              ? -5 * ((t - 0.4) / 0.2)
                              : t < 0.8
                              ? 5 * ((t - 0.6) / 0.2)
                              : 0.0;
                          return Transform.translate(
                            offset: Offset(dx, 0),
                            child: child,
                          );
                        },
                        child: _OtpInputRow(
                          controller: _otpController,
                          focusNode: _otpFocusNode,
                          length: 6,
                          hasError: _error != null || _expired,
                          isVerifying: _isVerifying,
                        ),
                      ),
                      if (_expired) ...[
                        const SizedBox(height: AppSpace.md),
                        _ErrorLine(
                          icon: Icons.timer_off_outlined,
                          text: AppStrings.otpExpired,
                        ),
                      ] else if (_error != null) ...[
                        const SizedBox(height: AppSpace.md),
                        _ErrorLine(
                          icon: Icons.error_outline_rounded,
                          text: _error!,
                        ),
                      ],
                      const SizedBox(height: AppSpace.xxl),
                      Center(
                        child: _isResending
                            ? const SizedBox(
                                width: AppSpace.xl,
                                height: AppSpace.xl,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.textOnDarkSoft,
                                  ),
                                ),
                              )
                            : GestureDetector(
                                onTap: canResend ? _resend : null,
                                child: Text(
                                  _resendCountdown > 0
                                      ? '${AppStrings.otpResend} ${Formatters.formatCountdown(Duration(seconds: _resendCountdown))}'
                                      : AppStrings.otpResend,
                                  style: TextStyle(
                                    color: canResend
                                        ? AppColors.textOnDarkSoft
                                        : AppColors.textOnDarkDim,
                                    fontSize: AppFontSize.f14,
                                    fontWeight: canResend
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: AppSpace.xxl),
                      if (_isVerifying)
                        const Center(
                          child: SizedBox(
                            width: AppSpace.xl,
                            height: AppSpace.xl,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.textOnDarkSoft,
                              ),
                            ),
                          ),
                        )
                      else
                        Text(
                          'Codes expire after 2 minutes.',
                          style: TextStyle(
                            color: AppColors.textOnDarkDim,
                            fontSize: AppFontSize.f12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ErrorLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.danger, size: 16),
        const SizedBox(width: AppSpace.xs),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpInputRow extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool hasError;
  final bool isVerifying;

  const _OtpInputRow({
    required this.controller,
    required this.focusNode,
    required this.length,
    this.hasError = false,
    this.isVerifying = false,
  });

  @override
  State<_OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<_OtpInputRow> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    widget.focusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});
  void _onFocusChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final isFocused = widget.focusNode.hasFocus;

    return Stack(
      children: [
        Row(
          children: List.generate(widget.length, (index) {
            final char = index < text.length ? text[index] : '';
            final isCurrent = index == text.length && isFocused;
            final isFilled = index < text.length;

            return Expanded(
              child: Container(
                height: 56,
                margin: EdgeInsets.only(
                  left: index == 0 ? 0 : AppSpace.xs,
                  right: index == widget.length - 1 ? 0 : AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textOnDark.withValues(alpha: 0.055),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(
                    color: widget.hasError
                        ? AppColors.danger
                        : isCurrent
                        ? AppColors.textOnDark.withValues(alpha: 0.45)
                        : isFilled
                        ? AppColors.textOnDark.withValues(alpha: 0.25)
                        : AppColors.textOnDark.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: widget.isVerifying && isFilled
                    ? const SizedBox(
                        width: AppSpace.md,
                        height: AppSpace.md,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.textOnDarkSoft,
                          ),
                        ),
                      )
                    : char.isNotEmpty
                    ? Text(
                        char,
                        style: const TextStyle(
                          color: AppColors.textOnDarkSoft,
                          fontSize: AppFontSize.f20,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : (isCurrent
                          ? Container(
                              width: 1.5,
                              height: AppSpace.xl,
                              color: AppColors.textOnDarkSoft,
                            )
                          : const SizedBox.shrink()),
              ),
            );
          }),
        ),
        Positioned.fill(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.number,
            maxLength: widget.length,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            enableInteractiveSelection: false,
            showCursor: false,
            cursorColor: AppColors.transparent,
            style: const TextStyle(
              color: AppColors.transparent,
              fontSize: AppFontSize.f1,
            ),
            decoration: const InputDecoration(
              counterText: '',
              fillColor: AppColors.transparent,
              filled: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}
