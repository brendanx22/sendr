import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import 'auth_form_ui.dart';
import 'auth_service.dart';

/// Two-step password recovery flow:
/// 1) Request a reset token by email (`POST /auth/forgot-password`).
/// 2) Enter the reset token + new password (`POST /auth/reset-password`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _requestFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _tokenController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 0; // 0 = request token, 1 = submit token & new password
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail?.trim() ?? '',
    );
    if (_emailController.text.isEmpty) {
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
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _requestToken() async {
    if (!_requestFormKey.currentState!.validate() || _isLoading) return;
    final email = _emailController.text.trim();
    setState(() {
      _isLoading = true;
      _statusBanner = null;
    });
    try {
      await ref.read(authServiceProvider.notifier).requestPasswordReset(email);
      if (!mounted) return;
      final usingBackend = ref.read(useBackendApiProvider);
      setState(() {
        _step = 1;
        _statusBanner = usingBackend
            ? 'If $email exists, a reset token was sent. Check your inbox (or Mailpit in local dev) and enter it below.'
            : 'Demo reset token generated for $email. Enter any token (or 123456) and your new password below.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not send reset email. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitReset() async {
    if (!_resetFormKey.currentState!.validate() || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      await ref
          .read(authServiceProvider.notifier)
          .confirmPasswordReset(
            token: _tokenController.text.trim(),
            newPassword: _newPasswordController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset complete. Sign in with your new password.',
          ),
        ),
      );
      final email = _emailController.text.trim();
      context.go(
        Uri(
          path: '/login',
          queryParameters: email.isEmpty ? null : {'email': email},
        ).toString(),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not reset password. Check your token and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goBack() {
    if (_isLoading) return;
    if (_step == 1) {
      setState(() => _step = 0);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
    onBack: _goBack,
    title: _step == 0 ? 'Forgot password' : 'Set new password',
    subtitle: _step == 0
        ? 'Enter your account email and we’ll send a reset token.'
        : 'Paste the reset token from your email and choose a new password.',
    headingSpacing: 22,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_statusBanner != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: AppColors.warmLineSoft.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.warmLine),
            ),
            child: Text(
              _statusBanner!,
              style: const TextStyle(
                color: AppColors.authText,
                fontSize: AppFontSize.f12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
        ],
        if (_step == 0)
          Form(
            key: _requestFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  key: const ValueKey('forgot-email-field'),
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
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
                const SizedBox(height: AppSpace.xxl),
                AuthPrimaryButton(
                  label: 'Send reset token',
                  isLoading: _isLoading,
                  onPressed: _requestToken,
                ),
                const SizedBox(height: AppSpace.md),
                TextButton(
                  key: const ValueKey('forgot-has-token-button'),
                  onPressed: _isLoading
                      ? null
                      : () => setState(() {
                          _step = 1;
                          _statusBanner = null;
                        }),
                  style: TextButton.styleFrom(foregroundColor: authAccentColor),
                  child: const Text(
                    'I already have a reset token',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          )
        else
          Form(
            key: _resetFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  key: const ValueKey('forgot-token-field'),
                  controller: _tokenController,
                  label: 'Reset token',
                  hint: 'Paste token from email',
                  icon: Icons.key_outlined,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final token = value?.trim() ?? '';
                    if (token.isEmpty) return 'Enter the reset token';
                    if (ref.read(useBackendApiProvider) && token.length < 20) {
                      return 'Enter the full reset token from your email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AuthTextField(
                  key: const ValueKey('forgot-new-password-field'),
                  controller: _newPasswordController,
                  label: 'New password',
                  hint: 'At least 8 characters',
                  icon: Icons.lock_outline_rounded,
                  textInputAction: TextInputAction.next,
                  obscureText: _obscurePassword,
                  onToggleVisibility: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  validator: (value) {
                    final pwd = value ?? '';
                    if (pwd.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AuthTextField(
                  key: const ValueKey('forgot-confirm-password-field'),
                  controller: _confirmPasswordController,
                  label: 'Confirm new password',
                  hint: 'Re-enter your new password',
                  icon: Icons.lock_outline_rounded,
                  textInputAction: TextInputAction.done,
                  obscureText: _obscureConfirm,
                  onToggleVisibility: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  validator: (value) {
                    if (value != _newPasswordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.xxl),
                AuthPrimaryButton(
                  label: 'Reset password',
                  isLoading: _isLoading,
                  onPressed: _submitReset,
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpace.md,
                  children: [
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => setState(() => _step = 0),
                      style: TextButton.styleFrom(
                        foregroundColor: authAccentColor,
                      ),
                      child: const Text(
                        'Request new token',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: _isLoading ? null : () => context.go('/login'),
                      style: TextButton.styleFrom(
                        foregroundColor: authMutedTextColor,
                      ),
                      child: const Text('Back to sign in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
