import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'auth_service.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final bool _obscurePassword = true;
  final bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    if (_formKey.currentState!.validate() && _agreeToTerms) {
      try {
        await ref.read(authServiceProvider.notifier).signup(
          '${_firstNameController.text} ${_lastNameController.text}',
          _emailController.text,
          '', // Phone not used in new design
          _passwordController.text,
        );
        // Navigate to OTP verification
        if (context.mounted) {
          context.go('/otp');
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Signup failed: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the terms and conditions'),
        ),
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
              // Full-screen top-right radial warm glow (seamlessly blended aura)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, -0.85), // Top-right corner
                      radius: 1.35,
                      colors: [
                        const Color(
                          0xFF705646,
                        ).withValues(alpha: 0.42), // Warm highlight core
                        const Color(
                          0xFF574235,
                        ).withValues(alpha: 0.25), // Soft aura
                        const Color(
                          0xFF3D2C22,
                        ).withValues(alpha: 0.10), // Outer subtle glow
                        const Color(
                          0xFF241811,
                        ).withValues(alpha: 0.03), // Fading transition
                        Colors.transparent, // Seamless blend
                      ],
                      stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                    ),
                  ),
                ),
              ),
              // Main content in a single scrollable view to handle error expanding & small screens naturally
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Headline
                        const Text(
                          'Create your\naccount',
                          style: TextStyle(
                            color: Color(0xFFf5f4f2),
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Subtext
                        const Text(
                          "You're a few details away from sending your first transfer home.",
                          style: TextStyle(
                            color: Color(0xFF888888),
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // First name / Last name side by side (50/50 width, 12px gap)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _PillTextField(
                                controller: _firstNameController,
                                labelText: 'First name',
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your first name';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _PillTextField(
                                controller: _lastNameController,
                                labelText: 'Last name',
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your last name';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Email address
                        _PillTextField(
                          controller: _emailController,
                          labelText: 'Email address',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your email';
                            }
                            if (!value.contains('@')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // Password
                        _PillTextField(
                          controller: _passwordController,
                          labelText: 'Password',
                          obscureText: _obscurePassword,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            if (value.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),

                        // Password helper text directly below Password field
                        const Text(
                          'Use 8+ characters with a number and a symbol.',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Confirm password
                        _PillTextField(
                          controller: _confirmPasswordController,
                          labelText: 'Confirm password',
                          obscureText: _obscureConfirmPassword,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Checkbox row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _agreeToTerms,
                                onChanged: (value) {
                                  setState(() {
                                    _agreeToTerms = value ?? false;
                                  });
                                },
                                activeColor: const Color(0xFFf5f4f2),
                                checkColor: const Color(0xFF0a0806),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                shape: const CircleBorder(),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.4),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RichText(
                                text: const TextSpan(
                                  style: TextStyle(
                                    color: Color(0xFFf5f4f2),
                                    fontSize: 14,
                                    height: 1.4,
                                  ),
                                  children: [
                                    TextSpan(text: "I agree to SendR's "),
                                    TextSpan(
                                      text: 'Terms of service',
                                      style: TextStyle(
                                        decoration: TextDecoration.underline,
                                        color: Color(0xFFc7c9cc),
                                      ),
                                    ),
                                    TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy policy',
                                      style: TextStyle(
                                        decoration: TextDecoration.underline,
                                        color: Color(0xFFc7c9cc),
                                      ),
                                    ),
                                    TextSpan(text: '.'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // Create account button
                        _SubmitButton(
                          onPressed: _handleSignup,
                          label: 'Create account',
                        ),
                        const SizedBox(height: 24),

                        // Divider
                        const _Divider(label: 'or continue with'),
                        const SizedBox(height: 20),

                        // Social buttons
                        !kIsWeb && Platform.isIOS
                            ? Row(
                                children: [
                                  Expanded(
                                    child: _SocialButton(
                                      icon: 'assets/icons/google.svg',
                                      onTap: () {
                                        // Google signup
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _SocialButton(
                                      icon: 'assets/icons/apple.svg',
                                      onTap: () {
                                        // Apple signup
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: _SocialButton(
                                      icon: 'assets/icons/google.svg',
                                      onTap: () {
                                        // Google signup
                                      },
                                    ),
                                  ),
                                ],
                              ),
                        const SizedBox(height: 28),

                        // Footer flowing naturally in scroll view
                        Center(
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                color: Color(0xFF888888),
                                fontSize: 14,
                              ),
                              children: [
                                const TextSpan(
                                  text: "Already have an account? ",
                                ),
                                TextSpan(
                                  text: 'Log in',
                                  style: const TextStyle(
                                    color: Color(0xFFc7c9cc),
                                    fontWeight: FontWeight.bold,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () => context.push('/login'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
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

class _PillTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;

  const _PillTextField({
    required this.controller,
    required this.labelText,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    const borderRadius = BorderRadius.all(Radius.circular(28));

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      cursorColor: const Color(0xFFF5F4F2),
      style: const TextStyle(color: Color(0xFFf5f4f2), fontSize: 15),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.055),
        hintText: labelText,
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.38),
          fontSize: 15,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: Color(0xFFFF5252), width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: Color(0xFFFF5252), width: 1),
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFFF5252),
          fontSize: 12,
          height: 1.3,
        ),
      ),
    );
  }
}

class _SubmitButton extends StatefulWidget {
  final Future<void> Function() onPressed;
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
      await widget.onPressed();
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
        onPressed: _isLoading ? null : _handlePress,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFf5f4f2),
          foregroundColor: const Color(0xFF0a0806),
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

class _Divider extends StatelessWidget {
  final String label;

  const _Divider({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF666666), fontSize: 14),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;

  const _SocialButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isApple = icon.contains('apple');

    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SvgPicture.asset(
            icon,
            width: 24,
            height: 24,
            colorFilter: isApple
                ? const ColorFilter.mode(Color(0xFFf5f4f2), BlendMode.srcIn)
                : null,
          ),
        ),
      ),
    );
  }
}
