import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';
import '../onboarding/data/onboarding_services.dart';

enum TwoFactorMethod { sms, authenticator }

class TwoFactorAuthScreen extends ConsumerStatefulWidget {
  const TwoFactorAuthScreen({super.key});

  @override
  ConsumerState<TwoFactorAuthScreen> createState() =>
      _TwoFactorAuthScreenState();
}

class _TwoFactorAuthScreenState extends ConsumerState<TwoFactorAuthScreen> {
  bool _isEnabled = false;
  bool _biometricsEnabled = false;
  bool _loadingSecurity = false;
  bool _emailVerified = false;
  List<Map<String, dynamic>> _activeSessions = const [];
  TwoFactorMethod? _selectedMethod;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadSecurityOverview);
  }

  Future<void> _loadSecurityOverview() async {
    if (!ref.read(useBackendApiProvider)) return;
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return;
    if (mounted) setState(() => _loadingSecurity = true);
    try {
      final data = await api.get('/me/security') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _emailVerified = data['emailVerified'] == true;
        _activeSessions = (data['activeSessions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
      });
    } catch (_) {
      // Keep cached security view if offline.
    } finally {
      if (mounted) setState(() => _loadingSecurity = false);
    }
  }

  Future<void> _revokeSession(String sessionId) async {
    try {
      await ref.read(apiClientProvider).delete('/me/sessions/$sessionId');
      await _loadSecurityOverview();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session revoked.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _setPin() async {
    final controller = TextEditingController();
    String? errorText;
    final chosenPin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Set 6-digit transfer PIN'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Choose a 6-digit PIN',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final pin = controller.text.trim();
                if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
                  setDialogState(() => errorText = 'Enter exactly 6 digits');
                  return;
                }
                if (ref.read(pinServiceProvider).isWeak(pin)) {
                  setDialogState(
                    () => errorText = 'Avoid repeated or sequential digits',
                  );
                  return;
                }
                Navigator.pop(dialogContext, pin);
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (chosenPin == null || !mounted) return;
    try {
      await ref.read(pinServiceProvider).setPin(chosenPin);
      if (!mounted) return;
      ref.read(authServiceProvider.notifier).markPinConfigured();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('6-digit transfer PIN saved.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save PIN: $e')),
      );
    }
  }

  Future<void> _changePassword() async {
    final currentCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorText;

    final result = await showDialog<({String current, String next})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
              ),
              const SizedBox(height: AppSpace.sm),
              TextField(
                controller: nextCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (min 8 chars)',
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirm new password',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (currentCtrl.text.isEmpty) {
                  setDialogState(() => errorText = 'Enter your current password');
                  return;
                }
                if (nextCtrl.text.length < 8) {
                  setDialogState(
                    () => errorText = 'New password must be at least 8 characters',
                  );
                  return;
                }
                if (nextCtrl.text != confirmCtrl.text) {
                  setDialogState(() => errorText = 'Passwords do not match');
                  return;
                }
                Navigator.pop(dialogContext, (
                  current: currentCtrl.text,
                  next: nextCtrl.text,
                ));
              },
              child: const Text('Update password'),
            ),
          ],
        ),
      ),
    );
    currentCtrl.dispose();
    nextCtrl.dispose();
    confirmCtrl.dispose();

    if (result == null || !mounted) return;
    try {
      await ref.read(authServiceProvider.notifier).changePassword(
            currentPassword: result.current,
            newPassword: result.next,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _verifyEmail() async {
    final tokenCtrl = TextEditingController();
    String? errorText;
    final token = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Verify your email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Paste the verification token sent to your email (check Mailpit in local dev), or resend a fresh token.',
              ),
              const SizedBox(height: AppSpace.md),
              TextField(
                controller: tokenCtrl,
                decoration: InputDecoration(
                  labelText: 'Verification token',
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    try {
                      final already = await ref
                          .read(authServiceProvider.notifier)
                          .resendEmailVerification();
                      if (!dialogContext.mounted) return;
                      if (already) {
                        Navigator.pop(dialogContext);
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              already
                                  ? 'Your email is already verified.'
                                  : 'Verification email sent.',
                            ),
                          ),
                        );
                      }
                    } catch (_) {}
                  },
                  child: const Text('Resend verification email'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final raw = tokenCtrl.text.trim();
                if (raw.length < 20) {
                  setDialogState(
                    () => errorText = 'Paste the full verification token',
                  );
                  return;
                }
                Navigator.pop(dialogContext, raw);
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
    tokenCtrl.dispose();

    if (token == null || !mounted) return;
    try {
      await ref.read(authServiceProvider.notifier).verifyEmailToken(token);
      await _loadSecurityOverview();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email verified.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pinConfigured = ref.watch(authServiceProvider).pinConfigured;
    return AppScaffold(
      title: 'Two-Factor Authentication',
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.xxxl),
      body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppColors.surfaceSoft,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.pin_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Transfer PIN',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        pinConfigured
                            ? 'PIN is set'
                            : 'Add a PIN for sensitive actions',
                      ),
                      trailing: TextButton(
                        onPressed: _setPin,
                        child: Text(pinConfigured ? 'Change' : 'Set up'),
                      ),
                    ),
                    if (ref.watch(useBackendApiProvider)) ...[
                      const Divider(height: 1),
                      ListTile(
                        key: const ValueKey('security-change-password-tile'),
                        leading: const Icon(
                          Icons.lock_reset_rounded,
                          color: AppColors.primary,
                        ),
                        title: const Text(
                          'Account password',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Update your sign-in password',
                        ),
                        trailing: TextButton(
                          onPressed: _changePassword,
                          child: const Text('Change'),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        key: const ValueKey('security-verify-email-tile'),
                        leading: Icon(
                          _emailVerified
                              ? Icons.mark_email_read_outlined
                              : Icons.mark_email_unread_outlined,
                          color: _emailVerified
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        title: const Text(
                          'Email verification',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          _emailVerified
                              ? 'Email address verified'
                              : 'Verify your email with token',
                        ),
                        trailing: _emailVerified
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.success,
                                size: 20,
                              )
                            : TextButton(
                                onPressed: _verifyEmail,
                                child: const Text('Verify'),
                              ),
                      ),
                    ],
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.fingerprint_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Biometric unlock',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Use this device’s biometrics in the demo',
                      ),
                      value: _biometricsEnabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) =>
                          setState(() => _biometricsEnabled = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.eighteen),
              // Status Card
              Container(
                padding: const EdgeInsets.all(AppSpace.xxl),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.warmLineSoft),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _isEnabled
                            ? AppColors.success.withValues(alpha: 0.15)
                            : AppColors.textSecondary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isEnabled
                            ? Icons.verified_rounded
                            : Icons.shield_outlined,
                        color: _isEnabled
                            ? AppColors.success
                            : AppColors.textSecondary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: AppSpace.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEnabled ? '2FA Enabled' : '2FA Disabled',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: AppFontSize.f18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            _isEnabled
                                ? 'Your account is protected with two-factor authentication'
                                : 'Add an extra layer of security to your account',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: AppFontSize.f13,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isEnabled,
                      onChanged: (value) {
                        setState(() {
                          _isEnabled = value;
                        });
                        if (value && _selectedMethod == null) {
                          _showMethodSelectionDialog();
                        }
                      },
                      activeThumbColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxxl),

              // Method Selection
              if (_isEnabled) ...[
                const Text(
                  'Authentication Method',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                _MethodTile(
                  icon: Icons.sms_rounded,
                  title: 'SMS Verification',
                  subtitle: 'Receive a code via text message',
                  method: TwoFactorMethod.sms,
                  selectedMethod: _selectedMethod,
                  onTap: () => _selectMethod(TwoFactorMethod.sms),
                ),
                const SizedBox(height: AppSpace.fourteen),
                _MethodTile(
                  icon: Icons.phonelink_lock_rounded,
                  title: 'Authenticator App',
                  subtitle: 'Use Google Authenticator or similar app',
                  method: TwoFactorMethod.authenticator,
                  selectedMethod: _selectedMethod,
                  onTap: () => _selectMethod(TwoFactorMethod.authenticator),
                ),
                const SizedBox(height: AppSpace.xxxl),
              ],

              // Info Section
              _buildInfoCard(
                Icons.info_outline_rounded,
                'About Two-Factor Authentication',
                '2FA adds an extra layer of security by requiring a second form of verification when you log in or make sensitive changes.',
              ),
              const SizedBox(height: AppSpace.lg),
              _buildInfoCard(
                Icons.security_rounded,
                'Recommended',
                'We strongly recommend enabling 2FA to protect your account and funds from unauthorized access.',
              ),
              if (ref.watch(useBackendApiProvider)) ...[
                const SizedBox(height: AppSpace.xxxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Active Sessions',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Text(
                      _emailVerified ? 'Email verified' : 'Email unverified',
                      style: TextStyle(
                        color: _emailVerified
                            ? AppColors.success
                            : AppColors.warning,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                if (_loadingSecurity)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpace.lg),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_activeSessions.isEmpty)
                  const Text(
                    'No active sessions found.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  for (final session in _activeSessions)
                    Card(
                      color: AppColors.surfaceSoft,
                      margin: const EdgeInsets.only(bottom: AppSpace.sm),
                      child: ListTile(
                        leading: const Icon(
                          Icons.devices_rounded,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          session['isCurrent'] == true
                              ? 'Current device'
                              : '${session['userAgent'] ?? 'Signed-in device'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'IP: ${session['ipAddress'] ?? 'unknown'}',
                        ),
                        trailing: session['isCurrent'] == true
                            ? const Chip(label: Text('Active'))
                            : TextButton(
                                onPressed: () => _revokeSession(
                                  session['id'] as String,
                                ),
                                child: const Text('Revoke'),
                              ),
                      ),
                    ),
              ],
            ],
          ),
    );
  }

  void _showMethodSelectionDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Choose Authentication Method'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DialogMethodTile(
              icon: Icons.sms_rounded,
              title: 'SMS',
              onTap: () {
                setState(() {
                  _selectedMethod = TwoFactorMethod.sms;
                });
                Navigator.pop(dialogContext);
              },
            ),
            const SizedBox(height: AppSpace.md),
            _DialogMethodTile(
              icon: Icons.phonelink_lock_rounded,
              title: 'Authenticator App',
              onTap: () {
                setState(() {
                  _selectedMethod = TwoFactorMethod.authenticator;
                });
                Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _selectMethod(TwoFactorMethod method) {
    setState(() {
      _selectedMethod = method;
    });
  }

  Widget _buildInfoCard(IconData icon, String title, String description) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: AppFontSize.f14,
                  ),
                ),
                const SizedBox(height: AppSpace.six),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: AppFontSize.f12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final TwoFactorMethod method;
  final TwoFactorMethod? selectedMethod;
  final VoidCallback onTap;

  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.method,
    required this.selectedMethod,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedMethod == method;
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.warmLineSoft,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  width: AppSpace.xxl,
                  height: AppSpace.xxl,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.card,
                    size: 16,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogMethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DialogMethodTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.warmLineSoft),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMutedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
