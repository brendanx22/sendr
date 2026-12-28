import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/onboarding_widgets.dart';
import 'auth_form_ui.dart';
import 'auth_service.dart';

/// App-launch quick PIN unlock screen for returning signed-in users.
class PinUnlockScreen extends ConsumerStatefulWidget {
  const PinUnlockScreen({super.key});

  @override
  ConsumerState<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends ConsumerState<PinUnlockScreen> {
  static const _length = 6;

  String _pin = '';
  bool _isLoading = false;
  bool _shake = false;
  String? _error;

  void _onDigit(String digit) {
    if (_isLoading || _pin.length >= _length) return;
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length == _length) {
      _submit();
    }
  }

  void _onBackspace() {
    if (_isLoading || _pin.isEmpty) return;
    setState(() {
      _error = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  void _fail(String message) {
    HapticFeedback.heavyImpact();
    setState(() {
      _error = message;
      _shake = true;
      _pin = '';
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _shake = false);
    });
  }

  Future<void> _submit() async {
    if (_isLoading || _pin.length != _length) return;
    final candidate = _pin;
    setState(() => _isLoading = true);
    try {
      final ok = await ref
          .read(authServiceProvider.notifier)
          .unlockWithPin(candidate);
      if (!mounted) return;
      if (!ok) {
        _fail("That PIN isn't right. Try again.");
        return;
      }
      context.go('/');
    } on ApiException catch (error) {
      if (!mounted) return;
      _fail(error.message);
    } catch (_) {
      if (!mounted) return;
      _fail('Could not verify your PIN. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _switchToRoute(String route) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authServiceProvider.notifier).logout();
      if (!mounted) return;
      context.go(route);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final rawName = (authState.fullName ?? '').trim();
    final email = (authState.email ?? '').trim();
    final displayName = rawName.isNotEmpty
        ? rawName
        : (email.contains('@') ? email.split('@').first : 'SendR Customer');

    return AuthPageFrame(
      onBack: () => _switchToRoute('/welcome'),
      title: displayName,
      subtitle: 'Enter your 6-digit PIN',
      headingSpacing: AppSpace.lg,
      headerHeightFraction: .34,
      minHeaderHeight: 220.0,
      maxHeaderHeight: 300.0,
      header: Column(
        children: [
          Container(
            key: const ValueKey('unlock-profile-avatar'),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.authPanel,
              boxShadow: [
                BoxShadow(
                  color: AppColors.warmBase.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: SendrGeometricAvatar(
              size: 76,
              gender: authState.gender,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            displayName,
            key: const ValueKey('unlock-profile-name'),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.authText,
              fontSize: AppFontSize.f22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            email.isNotEmpty
                ? '$email · Enter your 6-digit PIN'
                : 'Enter your 6-digit PIN to continue',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.authMutedText,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.xs),
          AnimatedSlide(
            offset: _shake ? const Offset(-0.04, 0) : Offset.zero,
            duration: const Duration(milliseconds: 60),
            child: PinDots(
              length: _length,
              filled: _pin.length,
              hasError: _error != null,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.authError,
                  size: 16,
                ),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.authError,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ] else if (_isLoading) ...[
            const SizedBox(height: AppSpace.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  'Unlocking…',
                  style: TextStyle(
                    color: authMutedTextColor,
                    fontSize: AppFontSize.f13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.xl),
          PinKeypad(onDigit: _onDigit, onBackspace: _onBackspace),
          const SizedBox(height: AppSpace.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.sm,
            children: [
              TextButton(
                key: const ValueKey('unlock-use-password-button'),
                onPressed: _isLoading ? null : () => _switchToRoute('/login'),
                child: const Text(
                  'Use password',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                key: const ValueKey('unlock-switch-account-button'),
                onPressed: _isLoading ? null : () => _switchToRoute('/welcome'),
                child: Text(
                  'Switch account',
                  style: TextStyle(
                    color: authMutedTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
