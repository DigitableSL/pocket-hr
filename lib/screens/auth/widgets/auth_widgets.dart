import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/models/auth/tenant_invite.dart';

/// Responsive dark-cyber scaffold shared by all Common HR Auth & Onboarding screens.
/// Constrains content to `<= 520dp` on tablets/foldables while preserving full-bleed
/// edge-to-edge ambient gradients.
class AuthScaffold extends StatelessWidget {
  final Widget child;
  final PreferredSizeWidget? appBar;
  final bool scrollable;
  final EdgeInsetsGeometry padding;
  final Widget? bottomBar;

  const AuthScaffold({
    super.key,
    required this.child,
    this.appBar,
    this.scrollable = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: CommonHrTheme.bgDark,
      extendBodyBehindAppBar: true,
      appBar: appBar,
      bottomNavigationBar: bottomBar,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: scrollable
              ? SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: content,
                )
              : content,
        ),
      ),
    );
  }
}

/// Consistent transparent AppBar with back button and optional step label.
PreferredSizeWidget buildAuthAppBar(
  BuildContext context, {
  String? title,
  VoidCallback? onBack,
  List<Widget>? actions,
  bool showBack = true,
}) {
  return AppBar(
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    automaticallyImplyLeading: false,
    leading: showBack
        ? IconButton(
            tooltip: 'Back',
            icon: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: CommonHrTheme.bgCard.withOpacity(0.8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CommonHrTheme.borderCard),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          )
        : null,
    title: title != null
        ? Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          )
        : null,
    actions: actions,
  );
}

/// Glowing circular emblem displayed at the top of auth screens.
class AuthHeroBadge extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final double size;

  const AuthHeroBadge({
    super.key,
    required this.icon,
    this.accentColor = CommonHrTheme.cyanAccent,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CommonHrTheme.blueElectric.withOpacity(0.18),
          border: Border.all(color: accentColor, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.32),
              blurRadius: 26,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: Icon(icon, size: size * 0.48, color: accentColor),
        ),
      ),
    );
  }
}

/// 3-step onboarding progress indicator (`Company` -> `Account` -> `Verify`).
class AuthStepIndicator extends StatelessWidget {
  final int currentStep; // 1-based: 1, 2, or 3
  final List<String> labels;

  const AuthStepIndicator({
    super.key,
    required this.currentStep,
    this.labels = const ['Company', 'Account', 'Verify'],
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: List.generate(labels.length * 2 - 1, (index) {
            if (index.isOdd) {
              final stepBefore = (index ~/ 2) + 1;
              final isCompleted = currentStep > stepBefore;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? CommonHrTheme.cyanAccent
                        : CommonHrTheme.borderCard,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }
            final stepNumber = (index ~/ 2) + 1;
            final isActive = stepNumber == currentStep;
            final isDone = stepNumber < currentStep;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: (isActive || isDone)
                    ? CommonHrTheme.primaryGradient
                    : null,
                color: (isActive || isDone) ? null : CommonHrTheme.bgCard,
                border: Border.all(
                  color: (isActive || isDone)
                      ? CommonHrTheme.cyanAccent
                      : CommonHrTheme.borderCard,
                  width: 1.5,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: CommonHrTheme.cyanAccent.withOpacity(0.4),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: isDone
                    ? const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white)
                    : Text(
                        '$stepNumber',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? Colors.white
                              : CommonHrTheme.textSecondary,
                        ),
                      ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(labels.length, (i) {
            final step = i + 1;
            final isHighlighted = step <= currentStep;
            return Text(
              labels[i],
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: step == currentStep ? FontWeight.w700 : FontWeight.w500,
                color: isHighlighted
                    ? CommonHrTheme.cyanAccent
                    : CommonHrTheme.textMuted,
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Glassmorphic verified company badge shown after scanning a QR or entering an Invite Code.
class TenantVerifiedCard extends StatelessWidget {
  final TenantInvite invite;
  final VoidCallback? onChange;
  final bool compact;

  const TenantVerifiedCard({
    super.key,
    required this.invite,
    this.onChange,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: CommonHrTheme.cardDecoration(
        borderRadius: BorderRadius.circular(18),
        borderColor: CommonHrTheme.cyanAccent.withOpacity(0.35),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 44 : 52,
            height: compact ? 44 : 52,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: CommonHrTheme.bgInput,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CommonHrTheme.cyanAccent.withOpacity(0.3),
              ),
            ),
            child: Image.asset(
              invite.localLogoAsset ?? 'assets/images/app_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.business_rounded,
                color: CommonHrTheme.cyanAccent,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        invite.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified_rounded,
                      color: CommonHrTheme.cyanAccent,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  invite.branchName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: CommonHrTheme.textSecondary,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _StatusChip(
                        label: invite.requiresApproval
                            ? 'Admin Approval Required'
                            : 'Instant Pre-Approved Access',
                        color: invite.requiresApproval
                            ? CommonHrTheme.orangeLeave
                            : CommonHrTheme.greenPresent,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (onChange != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: CommonHrTheme.cyanAccent,
              ),
              child: const Text(
                'Change',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// Cyber Dark styled TextFormField with accessible contrast and neon focus border.
class CyberTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final IconData prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;

  const CyberTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hintText,
    required this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: CommonHrTheme.textLight,
              letterSpacing: 0.2,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: CommonHrTheme.cyanAccent,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              color: CommonHrTheme.textMuted,
              fontSize: 14.5,
            ),
            prefixIcon: Icon(
              prefixIcon,
              color: CommonHrTheme.textSecondary,
              size: 20,
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: CommonHrTheme.bgInput,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: CommonHrTheme.borderCard),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: CommonHrTheme.borderCard),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: CommonHrTheme.cyanAccent,
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: CommonHrTheme.redRequest,
                width: 1.4,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: CommonHrTheme.redRequest,
                width: 1.6,
              ),
            ),
            errorStyle: const TextStyle(
              color: Color(0xFFFF6B8A),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Evaluates password strength on a 0..4 scale for live visual feedback.
class PasswordStrength {
  final int score; // 0..4
  final String label;
  final Color color;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasDigit;
  final bool hasSpecial;

  const PasswordStrength({
    required this.score,
    required this.label,
    required this.color,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasDigit,
    required this.hasSpecial,
  });

  factory PasswordStrength.evaluate(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    if (password.isEmpty) {
      return const PasswordStrength(
        score: 0,
        label: '',
        color: CommonHrTheme.textMuted,
        hasMinLength: false,
        hasUppercase: false,
        hasDigit: false,
        hasSpecial: false,
      );
    }

    int score = 0;
    if (hasMinLength) score++;
    if (hasUppercase) score++;
    if (hasDigit) score++;
    if (hasSpecial) score++;
    if (score == 0 && password.isNotEmpty) score = 1;

    switch (score) {
      case 1:
        return PasswordStrength(
          score: 1,
          label: 'Weak',
          color: CommonHrTheme.redRequest,
          hasMinLength: hasMinLength,
          hasUppercase: hasUppercase,
          hasDigit: hasDigit,
          hasSpecial: hasSpecial,
        );
      case 2:
        return PasswordStrength(
          score: 2,
          label: 'Fair',
          color: CommonHrTheme.orangeLeave,
          hasMinLength: hasMinLength,
          hasUppercase: hasUppercase,
          hasDigit: hasDigit,
          hasSpecial: hasSpecial,
        );
      case 3:
        return PasswordStrength(
          score: 3,
          label: 'Good',
          color: CommonHrTheme.cyanAccent,
          hasMinLength: hasMinLength,
          hasUppercase: hasUppercase,
          hasDigit: hasDigit,
          hasSpecial: hasSpecial,
        );
      default:
        return PasswordStrength(
          score: 4,
          label: 'Strong',
          color: CommonHrTheme.greenPresent,
          hasMinLength: hasMinLength,
          hasUppercase: hasUppercase,
          hasDigit: hasDigit,
          hasSpecial: hasSpecial,
        );
    }
  }
}

/// Live 4-bar password strength meter with micro-checklist pills.
class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final strength = PasswordStrength.evaluate(password);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ...List.generate(4, (i) {
                final active = i < strength.score;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 4,
                    margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: active ? strength.color : CommonHrTheme.borderCard,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 10),
              Text(
                strength.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: strength.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _ReqPill(label: '8+ chars', met: strength.hasMinLength),
              _ReqPill(label: 'Uppercase', met: strength.hasUppercase),
              _ReqPill(label: 'Number', met: strength.hasDigit),
              _ReqPill(label: 'Symbol', met: strength.hasSpecial),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReqPill extends StatelessWidget {
  final String label;
  final bool met;

  const _ReqPill({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    final color = met ? CommonHrTheme.greenPresent : CommonHrTheme.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: met ? CommonHrTheme.textLight : CommonHrTheme.textMuted,
            fontWeight: met ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// Inline dismissible error banner for auth failures.
class AuthErrorBanner extends StatelessWidget {
  final String? message;
  final VoidCallback? onDismiss;

  const AuthErrorBanner({super.key, this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: CommonHrTheme.redRequest.withOpacity(0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CommonHrTheme.redRequest.withOpacity(0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFFF6B8A),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message!,
              style: const TextStyle(
                color: Color(0xFFFFC2D0),
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.close_rounded,
                  color: Color(0xFFFFC2D0),
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full-width primary gradient CTA with tactile haptics & loading spinner.
class GlowingPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  const GlowingPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.isLoading = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onPressed != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Container(
        height: 54,
        decoration: CommonHrTheme.glowingButtonDecoration(
          borderRadius: BorderRadius.circular(28),
        ),
        child: ElevatedButton(
          onPressed: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 8),
                      Icon(icon, color: Colors.white, size: 19),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Secondary translucent glass button with cyan accent border.
class GlassOutlineButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color accentColor;

  const GlassOutlineButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.accentColor = CommonHrTheme.cyanAccent,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed != null
            ? () {
                HapticFeedback.selectionClick();
                onPressed!();
              }
            : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: CommonHrTheme.bgCard.withOpacity(0.55),
          foregroundColor: accentColor,
          side: BorderSide(color: accentColor.withOpacity(0.45), width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19, color: accentColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withOpacity(0.95),
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
