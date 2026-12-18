import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';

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
  TwoFactorMethod? _selectedMethod;

  Future<void> _setPin() async {
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Set transfer PIN'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Choose a 4-digit PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.length == 4),
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
    final valid = saved == true;
    controller.dispose();
    if (!mounted) return;
    if (valid) {
      ref.read(authServiceProvider.notifier).markPinConfigured();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfer PIN saved for this demo session.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pinConfigured = ref.watch(authServiceProvider).pinConfigured;
    return AppScaffold(
      title: 'Two-Factor Authentication',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.xxxl),
      body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppColors.card,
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
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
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
            ],
          ),
    );
  }

  void _showMethodSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text(
          'Choose Authentication Method',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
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
                Navigator.pop(context);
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
                Navigator.pop(context);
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
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.card,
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
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(width: AppSpace.lg),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
