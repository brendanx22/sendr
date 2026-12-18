import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

/// Canonical button. Variants: [AppButtonVariant.primary] (dark brand fill)
/// and [AppButtonVariant.secondary] (warm accent fill). Supports a loading
/// state that swaps the label for a spinner and blocks taps.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final double height;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.height = 54,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final (background, foreground, side) = switch (variant) {
      AppButtonVariant.primary => (
          AppColors.primary,
          AppColors.textOnDark,
          null,
        ),
      AppButtonVariant.secondary => (
          AppColors.secondary,
          AppColors.textOnDark,
          null,
        ),
      AppButtonVariant.outline => (
          AppColors.warmBase.withValues(alpha: 0.3),
          AppColors.textOnDark,
          BorderSide(color: AppColors.textOnDark.withValues(alpha: 0.2)),
        ),
    };
    final disabledBackground = switch (variant) {
      AppButtonVariant.primary => AppColors.primary.withValues(alpha: 0.6),
      AppButtonVariant.secondary => AppColors.secondary.withValues(alpha: 0.6),
      AppButtonVariant.outline => AppColors.card.withValues(alpha: 0.6),
    };
    final disabledForeground = variant == AppButtonVariant.outline
        ? AppColors.textOnDarkMuted
        : foreground;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: enabled ? background : disabledBackground,
          foregroundColor: enabled ? foreground : disabledForeground,
          disabledBackgroundColor: disabledBackground,
          disabledForegroundColor: disabledForeground,
          elevation: 0,
          shadowColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: side ?? BorderSide.none,
          ),
          textStyle: AppText.button.copyWith(fontSize: AppFontSize.f16),
        ),
        onPressed: enabled ? onPressed : null,
        child: isLoading
            ? SizedBox(
                width: AppSpace.twentytwo,
                height: AppSpace.twentytwo,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(foreground),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: AppSpace.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

enum AppButtonVariant { primary, secondary, outline }

/// Standard text field. Picks up InputDecorationTheme; this widget only adds
/// consistent vertical rhythm and an optional prefix/suffix.
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final int? maxLines;
  final int? maxLength;
  final String? counterText;
  final bool enabled;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final String? errorText;

  const AppTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.counterText,
    this.enabled = true,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      maxLines: obscureText ? 1 : maxLines,
      maxLength: maxLength,
      enabled: enabled,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        hintText: hintText,
        labelText: labelText,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppColors.textHint)
            : null,
        suffixIcon: suffix,
        counterText: counterText,
        errorText: errorText,
      ),
    );
  }
}

/// Standard card surface: white fill, warm border, soft shadow, 20px radius.
/// Pass [onTap] to make it tappable.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool bordered;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.xl),
    this.color,
    this.borderRadius = AppRadius.xl,
    this.onTap,
    this.bordered = true,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: bordered ? Border.all(color: AppColors.border) : null,
        boxShadow: AppShadows.tile,
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return card;

    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: card,
      ),
    );
  }
}

/// Standard page scaffold: themed background, consistent app bar and body
/// padding. Screens should use this instead of raw Scaffold + AppBar.
class AppScaffold extends StatelessWidget {
  final Widget body;
  final List<Widget>? actions;
  final Widget? leading;
  final String? title;
  final bool showBackButton;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool scrollable;
  final bool showAppBar;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final TextStyle? titleStyle;
  final bool centerTitle;

  const AppScaffold({
    super.key,
    this.title,
    required this.body,
    this.actions,
    this.leading,
    this.showBackButton = true,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.scrollable = false,
    this.showAppBar = true,
    this.padding,
    this.backgroundColor,
    this.titleStyle,
    this.centerTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    // Force full width: Scaffold gives the body loose constraints, and a
    // Column of only shrink-wrapped children would otherwise collapse to
    // its widest child and sit off-center.
    final fullWidthBody = SizedBox(width: double.infinity, child: body);
    final content = scrollable
        ? SafeArea(
            child: SingleChildScrollView(
              padding: padding ?? AppSpace.pagePadding,
              child: fullWidthBody,
            ),
          )
        : SafeArea(
            child: Padding(
              padding: padding ?? AppSpace.pagePadding,
              child: fullWidthBody,
            ),
          );

    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.background,
      appBar: showAppBar
          ? AppBar(
              backgroundColor: backgroundColor ?? AppColors.background,
              elevation: 0,
              automaticallyImplyLeading: showBackButton,
              leading: leading,
              title: Text(title ?? '', style: titleStyle),
              centerTitle: centerTitle,
              actions: actions,
            )
          : null,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      body: content,
    );
  }
}

/// Formatted monetary amount. Keeps currency styling consistent everywhere.
class AmountText extends StatelessWidget {
  final double amount;
  final String currency;
  final int decimals;
  final TextStyle? style;

  const AmountText({
    super.key,
    required this.amount,
    this.currency = 'USD',
    this.decimals = 2,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = amount.toStringAsFixed(decimals);
    return Text(
      '$currency $formatted',
      style: style ?? Theme.of(context).textTheme.titleLarge,
    );
  }
}

/// Semantic tone for [StatusChip].
enum StatusTone { success, warning, error, info, neutral }

/// Pill-shaped status indicator used for transaction/transfer states.
class StatusChip extends StatelessWidget {
  final String label;
  final StatusTone tone;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      StatusTone.success => (AppColors.success.withValues(alpha: 0.12), AppColors.success),
      StatusTone.warning => (AppColors.warning.withValues(alpha: 0.14), AppColors.warning),
      StatusTone.error => (AppColors.error.withValues(alpha: 0.12), AppColors.error),
      StatusTone.info => (AppColors.primary.withValues(alpha: 0.1), AppColors.primary),
      StatusTone.neutral => (AppColors.surfaceMuted, AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpace.xs + AppSpace.xs),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable recipient row: avatar initial, name, subtitle and optional
/// trailing widget (menu, chevron, chip...).
class RecipientTile extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? flag;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  const RecipientTile({
    super.key,
    required this.name,
    this.subtitle,
    this.flag,
    this.leading,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.tile,
          ),
          child: Row(
            children: [
              leading ??
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpace.xs + AppSpace.xs / 2),
                      Row(
                        children: [
                          if (flag != null) ...[
                            Text(flag!, style: const TextStyle(fontSize: AppFontSize.f12)),
                            const SizedBox(width: AppSpace.xs),
                          ],
                          Expanded(
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppFontSize.f13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpace.md),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
