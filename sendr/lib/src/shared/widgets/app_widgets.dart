import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';
import '../ui/sendr_ui.dart';

/// Canonical button. Variants: [AppButtonVariant.primary] (dark brand fill),
/// [AppButtonVariant.secondary] (warm accent fill), and
/// [AppButtonVariant.outline] (soft light surface with warm outline).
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
        AppColors.surfaceSoft,
        AppColors.textPrimary,
        const BorderSide(color: AppColors.warmLine),
      ),
    };
    final disabledBackground = switch (variant) {
      AppButtonVariant.primary => AppColors.surfaceSoft,
      AppButtonVariant.secondary => AppColors.secondary.withValues(alpha: 0.45),
      AppButtonVariant.outline => AppColors.surfaceSoft,
    };
    final disabledForeground = switch (variant) {
      AppButtonVariant.primary => AppColors.textMutedLight,
      AppButtonVariant.secondary => AppColors.textOnDark.withValues(alpha: 0.7),
      AppButtonVariant.outline => AppColors.textMutedLight,
    };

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
            borderRadius: BorderRadius.circular(AppRadius.pill),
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
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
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
            ? Icon(prefixIcon, color: AppColors.textMutedLight)
            : null,
        suffixIcon: suffix,
        counterText: counterText,
        errorText: errorText,
      ),
    );
  }
}

/// Standard card surface: soft neutral fill, subtle warm line, 20px radius.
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
    this.bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(borderRadius),
        border: bordered ? Border.all(color: AppColors.warmLineSoft) : null,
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

/// Standard page scaffold using SendR's curved warm-brown hero header over a
/// crisp white lower body. Screens should use this instead of raw Scaffold.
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
  final Widget? heroContent;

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
    this.heroContent,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final effectivePadding =
        padding ??
        const EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.xl,
          AppSpace.xl,
          AppSpace.xxxl,
        );

    final constrainedBody = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SizedBox(width: double.infinity, child: body),
      ),
    );

    final bodyArea = scrollable
        ? SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: effectivePadding,
            child: constrainedBody,
          )
        : SafeArea(
            top: !showAppBar,
            bottom: bottomNavigationBar == null,
            child: Padding(padding: effectivePadding, child: constrainedBody),
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: showAppBar
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        bottomNavigationBar: bottomNavigationBar,
        floatingActionButton: floatingActionButton,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showAppBar)
              SendrWarmHeroContainer(
                bottomRadius: AppRadius.xxxl,
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.xl,
                          AppSpace.md,
                          AppSpace.xl,
                          AppSpace.xl,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                if (leading != null)
                                  IconTheme(
                                    data: const IconThemeData(
                                      color: AppColors.textOnDark,
                                    ),
                                    child: leading!,
                                  )
                                else if (showBackButton && canPop)
                                  SendrHeroIconButton(
                                    onTap: () =>
                                        Navigator.of(context).maybePop(),
                                  )
                                else
                                  const SizedBox(width: 44),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpace.sm,
                                    ),
                                    child: Text(
                                      title ?? '',
                                      textAlign: centerTitle
                                          ? TextAlign.center
                                          : TextAlign.start,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          (titleStyle ??
                                                  const TextStyle(
                                                    fontSize: AppFontSize.f18,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.2,
                                                  ))
                                              .copyWith(
                                                color: AppColors.textOnDark,
                                              ),
                                    ),
                                  ),
                                ),
                                if (actions != null && actions!.isNotEmpty)
                                  IconTheme(
                                    data: const IconThemeData(
                                      color: AppColors.textOnDark,
                                    ),
                                    child: TextButtonTheme(
                                      data: TextButtonThemeData(
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              AppColors.authHeroLine,
                                          textStyle: const TextStyle(
                                            fontSize: AppFontSize.f13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: actions!,
                                      ),
                                    ),
                                  )
                                else
                                  const SizedBox(width: 44),
                              ],
                            ),
                            if (heroContent != null) ...[
                              const SizedBox(height: AppSpace.lg),
                              heroContent!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(child: bodyArea),
          ],
        ),
      ),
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
      StatusTone.success => (AppColors.successSoft, AppColors.success),
      StatusTone.warning => (
        AppColors.warning.withValues(alpha: 0.14),
        AppColors.warning,
      ),
      StatusTone.error => (
        AppColors.error.withValues(alpha: 0.12),
        AppColors.error,
      ),
      StatusTone.info => (
        AppColors.primary.withValues(alpha: 0.1),
        AppColors.primary,
      ),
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: AppFontSize.f12,
                fontWeight: FontWeight.w800,
              ),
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
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              leading ??
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.warmMid,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              const SizedBox(width: AppSpace.fourteen),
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
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpace.xs),
                      Row(
                        children: [
                          if (flag != null) ...[
                            Text(
                              flag!,
                              style: const TextStyle(fontSize: AppFontSize.f12),
                            ),
                            const SizedBox(width: AppSpace.xs),
                          ],
                          Expanded(
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textMutedLight,
                                fontSize: AppFontSize.f12,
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
