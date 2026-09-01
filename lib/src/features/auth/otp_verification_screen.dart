import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'auth_service.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  bool _isResending = false;
  int _resendCountdown = 30;

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
    _otpController.addListener(_onOtpChanged);
    // Auto-focus the OTP input
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _otpFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _otpController.removeListener(_onOtpChanged);
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _onOtpChanged() {
    if (_otpController.text.length == 6) {
      _handleVerify();
    }
  }

  void _startResendCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() {
        if (_resendCountdown > 0) {
          _resendCountdown--;
        }
      });
      return _resendCountdown > 0;
    });
  }

  Future<void> _handleVerify() async {
    final otp = _otpController.text;
    if (otp.length == 6) {
      try {
        await ref.read(authServiceProvider.notifier).verifyOtp(otp);
        // Router will automatically redirect after OTP verification
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('OTP verification failed: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the full 6-digit code')),
      );
    }
  }

  Future<void> _handleResend() async {
    if (_resendCountdown == 0) {
      setState(() {
        _isResending = true;
      });
      // Mock resend OTP
      await Future.delayed(const Duration(seconds: 1));
      if (!context.mounted) return;
      setState(() {
        _isResending = false;
        _resendCountdown = 30;
        _startResendCountdown();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification code resent successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0806),
      body: SizedBox.expand(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF3A2F28), // Warm dark top
                Color(0xFF29201B), // Smooth transition
                Color(0xFF1B1410), // Mid dark transition
                Color(0xFF110D09), // Deep dark transition
                Color(0xFF0A0806), // Pure dark bottom
              ],
              stops: [0.0, 0.28, 0.55, 0.80, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Top-right radial warm aura highlight
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, -0.85),
                      radius: 1.35,
                      colors: [
                        const Color(0xFF705646).withValues(alpha: 0.42),
                        const Color(0xFF574235).withValues(alpha: 0.25),
                        const Color(0xFF3D2C22).withValues(alpha: 0.10),
                        const Color(0xFF241811).withValues(alpha: 0.03),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                    ),
                  ),
                ),
              ),
              // Main content
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Circular back button
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                              width: 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              ref.read(authServiceProvider.notifier).logout();
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/welcome');
                              }
                            },
                            customBorder: const CircleBorder(),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              color: Color(0xFFf5f4f2),
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Headline
                      const Text(
                        'We sent you a\nverification code',
                        style: TextStyle(
                          color: Color(0xFFf5f4f2),
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 36),

                      // 6-digit OTP input boxes
                      _OtpInputRow(
                        controller: _otpController,
                        focusNode: _otpFocusNode,
                        length: 6,
                      ),
                      const SizedBox(height: 24),

                      // Helper text with target email
                      Consumer(
                        builder: (context, ref, child) {
                          final authState = ref.watch(authServiceProvider);
                          final email = authState.email ?? 'fortune@sendr.app';
                          return Text(
                            'Enter the 6-digit code sent to\n$email',
                            style: const TextStyle(
                              color: Color(0xFF888888),
                              fontSize: 14,
                              height: 1.4,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 32),

                      // Resend timer
                      Center(
                        child: _isResending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFFf5f4f2),
                                  ),
                                ),
                              )
                            : GestureDetector(
                                onTap: _resendCountdown == 0
                                    ? _handleResend
                                    : null,
                                child: Text(
                                  _resendCountdown > 0
                                      ? 'Resend code in ${_resendCountdown}s'
                                      : 'Resend code',
                                  style: TextStyle(
                                    color: _resendCountdown == 0
                                        ? const Color(0xFFf5f4f2)
                                        : const Color(0xFF888888),
                                    fontSize: 14,
                                    fontWeight: _resendCountdown == 0
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 32),

                      // Verify button
                      _SubmitButton(onPressed: _handleVerify, label: 'Verify'),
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

class _OtpInputRow extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;

  const _OtpInputRow({
    required this.controller,
    required this.focusNode,
    required this.length,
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

  void _onTextChanged() {
    setState(() {});
  }

  void _onFocusChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final isFocused = widget.focusNode.hasFocus;

    return Stack(
      children: [
        // 1. Background 6 OTP boxes
        Row(
          children: List.generate(widget.length, (index) {
            final char = index < text.length ? text[index] : '';
            final isCurrent = index == text.length && isFocused;
            final isFilled = index < text.length;

            return Expanded(
              child: Container(
                height: 56,
                margin: EdgeInsets.only(
                  left: index == 0 ? 0 : 4,
                  right: index == widget.length - 1 ? 0 : 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.055),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isCurrent
                        ? Colors.white.withValues(alpha: 0.45)
                        : isFilled
                        ? Colors.white.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: char.isNotEmpty
                    ? Text(
                        char,
                        style: const TextStyle(
                          color: Color(0xFFf5f4f2),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : (isCurrent
                          ? Container(
                              width: 1.5,
                              height: 20,
                              color: const Color(0xFFf5f4f2),
                            )
                          : const SizedBox.shrink()),
              ),
            );
          }),
        ),

        // 2. Transparent TextField on TOP of Stack to capture all tap and key events directly
        Positioned.fill(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: TextInputType.number,
            maxLength: widget.length,
            enableInteractiveSelection: false,
            showCursor: false,
            cursorColor: Colors.transparent,
            style: const TextStyle(color: Colors.transparent, fontSize: 1),
            decoration: const InputDecoration(
              counterText: '',
              fillColor: Colors.transparent,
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

class _SubmitButton extends StatefulWidget {
  final Future<void> Function()? onPressed;
  final String label;

  const _SubmitButton({required this.onPressed, required this.label});

  @override
  State<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<_SubmitButton> {
  bool _isLoading = false;

  Future<void> _handlePress() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });
    try {
      await widget.onPressed?.call();
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ElevatedButton(
        onPressed: widget.onPressed == null || _isLoading ? null : _handlePress,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFf5f4f2),
          foregroundColor: const Color(0xFF0a0806),
          disabledBackgroundColor: const Color(
            0xFFf5f4f2,
          ).withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0a0806)),
                ),
              )
            : Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
