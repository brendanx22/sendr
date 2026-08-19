import 'dart:io';
import 'dart:ui';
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
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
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
          context.push('/otp');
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
      body: Container(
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
                      const Color(0xFF705646).withValues(alpha: 0.42), // Warm highlight core
                      const Color(0xFF574235).withValues(alpha: 0.25), // Soft aura
                      const Color(0xFF3D2C22).withValues(alpha: 0.10), // Outer subtle glow
                      const Color(0xFF241811).withValues(alpha: 0.03), // Fading transition
                      Colors.transparent,                             // Seamless blend
                    ],
                    stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                  ),
                ),
              ),
            ),
            // Main content
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
                      const SizedBox(height: 16),
                      
                      // Subtext
                      const Text(
                        "You're a few details away from sending your first transfer home.",
                        style: TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // First name / Last name side by side
                      Row(
                        children: [
                          Expanded(
                            child: _GlassTextField(
                              controller: _firstNameController,
                              labelText: 'First name',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your first name';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _GlassTextField(
                              controller: _lastNameController,
                              labelText: 'Last name',
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your last name';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Email address
                      _GlassTextField(
                        controller: _emailController,
                        labelText: 'Email address',
                        keyboardType: TextInputType.emailAddress,
                        prefixIconSvg: 'assets/icons/mail.svg',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!value.contains('@')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      // Password
                      _GlassTextField(
                        controller: _passwordController,
                        labelText: 'Password',
                        obscureText: _obscurePassword,
                        prefixIconSvg: 'assets/icons/lock.svg',
                        suffixIconSvg: _obscurePassword ? 'assets/icons/eye.svg' : 'assets/icons/eye-off.svg',
                        onSuffixIconPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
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
                      const SizedBox(height: 8),
                      
                      // Password helper text
                      const Text(
                        'Use 8+ characters with a number and a symbol.',
                        style: TextStyle(
                          color: Color(0xFF666666),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Confirm password
                      _GlassTextField(
                        controller: _confirmPasswordController,
                        labelText: 'Confirm password',
                        obscureText: _obscureConfirmPassword,
                        prefixIconSvg: 'assets/icons/lock.svg',
                        suffixIconSvg: _obscureConfirmPassword ? 'assets/icons/eye.svg' : 'assets/icons/eye-off.svg',
                        onSuffixIconPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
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
                      const SizedBox(height: 24),
                      
                      // Checkbox row
                      Row(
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
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: const CircleBorder(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                  color: Color(0xFFf5f4f2),
                                  fontSize: 14,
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
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      
                      // Create account button
                      _SubmitButton(
                        onPressed: _handleSignup,
                        label: 'Create account',
                      ),
                      const SizedBox(height: 32),
                      
                      // Divider
                      const _Divider(label: 'or continue with'),
                      const SizedBox(height: 24),
                      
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
                      const SizedBox(height: 32),
                      
                      // Footer
                      Center(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              color: Color(0xFF888888),
                              fontSize: 14,
                            ),
                            children: [
                              const TextSpan(text: "Already have an account? "),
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
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassTextField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final TextInputType? keyboardType;
  final String? prefixIconSvg;
  final String? suffixIconSvg;
  final VoidCallback? onSuffixIconPressed;
  final bool obscureText;
  final String? Function(String?)? validator;

  const _GlassTextField({
    required this.controller,
    required this.labelText,
    this.keyboardType,
    this.prefixIconSvg,
    this.suffixIconSvg,
    this.onSuffixIconPressed,
    this.obscureText = false,
    this.validator,
  });

  @override
  State<_GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<_GlassTextField> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      onFocusChange: (hasFocus) {
        setState(() {
          _isFocused = hasFocus;
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: _isFocused ? 0.08 : 0.055),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isFocused 
                ? const Color(0xFFC7C9CC).withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.09),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: TextFormField(
              controller: widget.controller,
              keyboardType: widget.keyboardType,
              obscureText: widget.obscureText,
              validator: widget.validator,
              cursorColor: const Color(0xFFF5F4F2),
              style: const TextStyle(
                color: Color(0xFFf5f4f2),
                fontSize: 16,
              ),
              decoration: InputDecoration(
                filled: false,
                hintText: widget.labelText,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 14.5,
                ),
                prefixIcon: widget.prefixIconSvg != null
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.asset(
                          widget.prefixIconSvg!,
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                            _isFocused 
                                ? const Color(0xFFC7C9CC)
                                : Colors.white.withValues(alpha: 0.6),
                            BlendMode.srcIn,
                          ),
                        ),
                      )
                    : null,
                suffixIcon: widget.suffixIconSvg != null
                    ? IconButton(
                        icon: SvgPicture.asset(
                          widget.suffixIconSvg!,
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                            _isFocused 
                                ? const Color(0xFFC7C9CC)
                                : Colors.white.withValues(alpha: 0.6),
                            BlendMode.srcIn,
                          ),
                        ),
                        onPressed: widget.onSuffixIconPressed,
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final String label;

  const _SubmitButton({
    required this.onPressed,
    required this.label,
  });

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
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handlePress,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFf5f4f2),
          foregroundColor: const Color(0xFF0a0806),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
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
            style: const TextStyle(
              color: Color(0xFF666666),
              fontSize: 14,
            ),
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

  const _SocialButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isApple = icon.contains('apple');
    
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SvgPicture.asset(
                icon,
                width: 24,
                height: 24,
                colorFilter: isApple
                    ? const ColorFilter.mode(
                        Color(0xFFf5f4f2),
                        BlendMode.srcIn,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}