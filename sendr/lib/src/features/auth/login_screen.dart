import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import 'auth_form_ui.dart';
import 'auth_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _pinController = TextEditingController();
  bool _usePinLogin = false;
  bool _obscurePassword = true;
  bool _obscurePin = true;
  bool _rememberMe = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final remembered = await ref
          .read(authServiceProvider.notifier)
          .loadRememberedEmail();
      if (mounted &&
          remembered != null &&
          remembered.isNotEmpty &&
          _emailController.text.isEmpty) {
        _emailController.text = remembered;
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      final auth = ref.read(authServiceProvider.notifier);
      if (_usePinLogin) {
        await auth.loginWithPin(
          _emailController.text.trim(),
          _pinController.text.trim(),
          rememberMe: _rememberMe,
        );
      } else {
        await auth.login(
          _emailController.text.trim(),
          _passwordController.text,
          rememberMe: _rememberMe,
        );
      }
      if (!mounted) return;
      if (ref.read(useBackendApiProvider) || _usePinLogin) {
        context.go('/');
      } else {
        context.push('/otp');
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not log in: $error')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showPasswordHelp() async {
    if (!ref.read(useBackendApiProvider)) {
      final openSupport = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reset your password'),
          content: const Text(
            'Password resets for this demo are handled by SendR support.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Contact support'),
            ),
          ],
        ),
      );
      if (openSupport == true && mounted) context.push('/support');
      return;
    }

    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset your password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your email to receive a password reset token (check Mailpit in local dev).',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Send reset email'),
          ),
        ],
      ),
    );
    final email = emailCtrl.text.trim();
    emailCtrl.dispose();

    if (sent == true && email.isNotEmpty && mounted) {
      await ref.read(authServiceProvider.notifier).requestPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('If that email exists, a reset token has been sent.'),
        ),
      );
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
    onBack: _goBack,
    title: 'Sign in',
    subtitle: '',
    headingSpacing: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthFormCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpace.xs),
                  decoration: BoxDecoration(
                    color: AppColors.warmLineSoft.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _LoginModePill(
                          label: 'Password',
                          selected: !_usePinLogin,
                          onTap: () => setState(() => _usePinLogin = false),
                        ),
                      ),
                      Expanded(
                        child: _LoginModePill(
                          label: '6-digit PIN',
                          selected: _usePinLogin,
                          onTap: () => setState(() => _usePinLogin = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.xl),
                AuthTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'demo@email.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Enter your email address';
                    if (!email.contains('@') || !email.contains('.')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.xl),
                if (_usePinLogin)
                  AuthTextField(
                    key: const ValueKey('login-pin-field'),
                    controller: _pinController,
                    label: '6-digit PIN',
                    hint: '••••••',
                    icon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    maxLength: 6,
                    obscureText: _obscurePin,
                    onToggleVisibility: () =>
                        setState(() => _obscurePin = !_obscurePin),
                    validator: (value) {
                      final pin = (value ?? '').trim();
                      if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
                        return 'Enter your 6-digit PIN';
                      }
                      return null;
                    },
                  )
                else
                  AuthTextField(
                    key: const ValueKey('login-password-field'),
                    controller: _passwordController,
                    label: 'Password',
                    hint: 'Enter your password',
                    icon: Icons.lock_outline_rounded,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    obscureText: _obscurePassword,
                    onToggleVisibility: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your password'
                        : null,
                  ),
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (value) =>
                          setState(() => _rememberMe = value ?? false),
                      activeColor: authAccentColor,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: BorderSide(color: authAccentColor),
                    ),
                    Text(
                      'Remember me',
                      style: TextStyle(color: authMutedTextColor, fontSize: AppFontSize.f12),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _showPasswordHelp,
                      style: TextButton.styleFrom(
                        foregroundColor: authAccentColor,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(fontSize: AppFontSize.f11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxxl),
                AuthPrimaryButton(
                  label: _usePinLogin ? 'Login with PIN' : 'Login',
                  isLoading: _isLoading,
                  onPressed: _handleLogin,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.fourteen),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                'Don’t have an account?',
                style: TextStyle(color: authMutedTextColor, fontSize: AppFontSize.f11),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/signup'),
              style: TextButton.styleFrom(
                foregroundColor: authAccentColor,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Sign up',
                style: TextStyle(fontSize: AppFontSize.f11, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _LoginModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LoginModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        decoration: BoxDecoration(
          color: selected ? authAccentColor : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.textOnDark : AppColors.authMutedText,
            fontSize: AppFontSize.f12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
