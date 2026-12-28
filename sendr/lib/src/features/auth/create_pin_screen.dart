import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/onboarding_widgets.dart';
import 'auth_form_ui.dart';
import 'auth_service.dart';
import '../onboarding/data/onboarding_services.dart';

/// Two-step PIN creation (create → confirm) on the light auth panel.
/// Uses [PinDots] + [PinKeypad]; the PIN itself is never stored in state
/// longer than needed and is persisted as a salted hash by [PinService].
class CreatePinScreen extends ConsumerStatefulWidget {
  const CreatePinScreen({super.key});

  @override
  ConsumerState<CreatePinScreen> createState() => _CreatePinScreenState();
}

class _CreatePinScreenState extends ConsumerState<CreatePinScreen> {
  static const _length = 6;

  String _createPin = '';
  String _confirmPin = '';
  int _step = 0; // 0 = create, 1 = confirm
  bool _isLoading = false;
  String? _error;
  bool _shake = false;

  bool get _isConfirm => _step == 1;
  String get _current => _isConfirm ? _confirmPin : _createPin;

  void _onDigit(String digit) {
    if (_isLoading) return;
    setState(() {
      _error = null;
      if (_isConfirm) {
        if (_confirmPin.length < _length) _confirmPin += digit;
      } else {
        if (_createPin.length < _length) _createPin += digit;
      }
    });
    _maybeAdvance();
  }

  void _onBackspace() {
    if (_isLoading) return;
    setState(() {
      _error = null;
      if (_isConfirm) {
        if (_confirmPin.isNotEmpty) {
          _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
        }
      } else {
        if (_createPin.isNotEmpty) {
          _createPin = _createPin.substring(0, _createPin.length - 1);
        }
      }
    });
  }

  void _maybeAdvance() {
    if (_current.length != _length) return;
    if (!_isConfirm) {
      // Validate weak PIN before moving to confirm.
      if (ref.read(pinServiceProvider).isWeak(_createPin)) {
        _fail(AppStrings.pinWeak);
        return;
      }
      setState(() => _step = 1);
      return;
    }
    _submit();
  }

  void _fail(String message) {
    HapticFeedback.heavyImpact();
    setState(() {
      _error = message;
      _shake = true;
      _createPin = '';
      _confirmPin = '';
      _step = 0;
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _shake = false);
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (_confirmPin != _createPin) {
      _fail(AppStrings.pinMismatch);
      return;
    }
    setState(() => _isLoading = true);
    try {
      // PIN is stored as a salted hash — never the raw value.
      await ref.read(pinServiceProvider).setPin(_createPin);
      if (!mounted) return;
      ref.read(authServiceProvider.notifier).markPinConfigured();
      context.go('/onboarding/biometric');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goBack() {
    if (_isLoading) return;
    if (_isConfirm) {
      setState(() {
        _step = 0;
        _error = null;
        _confirmPin = '';
      });
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageFrame(
      onBack: _isLoading ? () {} : _goBack,
      title: _isConfirm
          ? AppStrings.pinConfirmTitle
          : AppStrings.pinCreateTitle,
      subtitle: _isConfirm
          ? 'Enter the same 6 digits again.'
          : 'This PIN protects your account and approves transfers.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.xl),
          AnimatedSlide(
            offset: _shake ? const Offset(-0.04, 0) : Offset.zero,
            duration: const Duration(milliseconds: 60),
            child: PinDots(
              length: _length,
              filled: _current.length,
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
          ],
          const SizedBox(height: AppSpace.xxl),
          PinKeypad(onDigit: _onDigit, onBackspace: _onBackspace),
          const SizedBox(height: AppSpace.lg),
          Center(
            child: Text(
              _isLoading ? 'Saving…' : AppStrings.pinInfo,
              style: TextStyle(
                color: authMutedTextColor,
                fontSize: AppFontSize.f12,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
