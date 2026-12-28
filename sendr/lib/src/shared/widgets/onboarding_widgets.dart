import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared onboarding/KYC widgets not covered by app_widgets.dart.

/// "Step x of 3" indicator with a back affordance.
class StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final VoidCallback? onBack;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            tooltip: 'Back',
          )
        else
          const SizedBox(width: 48),
        Expanded(
          child: Column(
            children: [
              Row(
                children: List.generate(totalSteps, (i) {
                  final filled = i < currentStep;
                  final active = i == currentStep - 1;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(
                        right: i == totalSteps - 1 ? 0 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: filled || active
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              Text(
                'Step $currentStep of $totalSteps',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}

/// Six dots that fill as a PIN is typed. Announces progress to screen readers.
class PinDots extends StatelessWidget {
  final int length;
  final int filled;
  final bool hasError;

  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$filled of $length digits entered',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(length, (i) {
          final isFilled = i < filled;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 10),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hasError
                  ? theme.colorScheme.error
                  : isFilled
                      ? theme.colorScheme.primary
                      : Colors.transparent,
              border: Border.all(
                color: hasError
                    ? theme.colorScheme.error
                    : isFilled
                        ? theme.colorScheme.primary
                        : theme.dividerColor,
                width: 2,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Custom numeric keypad (0–9, backspace) with haptic feedback.
class PinKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var col = 0; col < 3; col++)
                  _key(context, row * 3 + col + 1),
              ],
            ),
          ),
      ],
    );
  }

  /// Grid positions 1–12: 1–9 are digits, 10 is blank, 11 is '0', 12 is ⌫.
  Widget _key(BuildContext context, int index) {
    if (index == 10) return const SizedBox(width: 72, height: 72);
    if (index == 12) {
      return _KeyButton(
        label: '⌫',
        semanticLabel: 'Delete',
        onTap: onBackspace,
      );
    }
    final digit = index == 11 ? '0' : '$index';
    return _KeyButton(
      label: digit,
      semanticLabel: digit,
      onTap: () => onDigit(digit),
    );
  }
}

class _KeyButton extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  const _KeyButton({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(36),
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: Text(
              label,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
