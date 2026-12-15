import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Ant Design 5.0 Design Tokens and Component System for ValuPro Field
/// Delivers an authentic enterprise look: crisp borders, refined micro-animations,
/// professional status tags, and polished form components.
class AntColors {
  // Primary (Ant Design Blue 6)
  static const Color primary = Color(0xFF1677FF);
  static const Color primaryHover = Color(0xFF4096FF);
  static const Color primaryActive = Color(0xFF0958D9);
  static const Color primaryBg = Color(0xFFE6F4FF);
  static const Color primaryBorder = Color(0xFF91CAFF);

  // Success (Ant Design Green 6)
  static const Color success = Color(0xFF52C41A);
  static const Color successHover = Color(0xFF73D13D);
  static const Color successBg = Color(0xFFF6FFED);
  static const Color successBorder = Color(0xFFB7EB8F);

  // Warning (Ant Design Gold 6)
  static const Color warning = Color(0xFFFAAD14);
  static const Color warningHover = Color(0xFFFFC53D);
  static const Color warningBg = Color(0xFFFFFBE6);
  static const Color warningBorder = Color(0xFFFFE58F);

  // Error (Ant Design Red 6)
  static const Color error = Color(0xFFFF4D4F);
  static const Color errorHover = Color(0xFFFF7875);
  static const Color errorBg = Color(0xFFFFF2F0);
  static const Color errorBorder = Color(0xFFFFCCC7);

  // Purple / Geek (Ant Design Purple 6)
  static const Color purple = Color(0xFF722ED1);
  static const Color purpleBg = Color(0xFFF9F0FF);
  static const Color purpleBorder = Color(0xFFD3ADF7);

  // Cyan (Ant Design Cyan 6)
  static const Color cyan = Color(0xFF13C2C2);
  static const Color cyanBg = Color(0xFFE6FFFB);
  static const Color cyanBorder = Color(0xFF87E8DE);

  // Neutral / Typography (Slate Scale)
  static const Color textPrimary = Color(0xFF1F1F1F);
  static const Color textSecondary = Color(0xFF595959);
  static const Color textTertiary = Color(0xFF8C8C8C);
  static const Color textQuaternary = Color(0xFFBFBFBF);

  // Borders & Dividers
  static const Color border = Color(0xFFD9D9D9);
  static const Color borderSecondary = Color(0xFFF0F0F0);
  static const Color borderDark = Color(0xFF334155);

  // Surfaces & Backgrounds
  static const Color bgLayout = Color(0xFFF5F7FA);
  static const Color bgContainer = Colors.white;
  static const Color bgElevated = Colors.white;
  static const Color bgMuted = Color(0xFFFAFAFA);
}

/// Ant Design Tag Pill Component with status styling and optional dot/icon
class AntTag extends StatelessWidget {
  final String text;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final IconData? icon;
  final bool showDot;
  final VoidCallback? onTap;

  const AntTag({
    super.key,
    required this.text,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    this.icon,
    this.showDot = false,
    this.onTap,
  });

  /// Processing (Blue)
  factory AntTag.processing({
    required String text,
    IconData? icon,
    bool showDot = false,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: AntColors.primary,
      backgroundColor: AntColors.primaryBg,
      borderColor: AntColors.primaryBorder,
      icon: icon,
      showDot: showDot,
      onTap: onTap,
    );
  }

  /// Success (Green)
  factory AntTag.success({
    required String text,
    IconData? icon,
    bool showDot = false,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: const Color(0xFF389E0D),
      backgroundColor: AntColors.successBg,
      borderColor: AntColors.successBorder,
      icon: icon,
      showDot: showDot,
      onTap: onTap,
    );
  }

  /// Warning (Gold / Orange)
  factory AntTag.warning({
    required String text,
    IconData? icon,
    bool showDot = false,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: const Color(0xFFD48806),
      backgroundColor: AntColors.warningBg,
      borderColor: AntColors.warningBorder,
      icon: icon,
      showDot: showDot,
      onTap: onTap,
    );
  }

  /// Error (Red)
  factory AntTag.error({
    required String text,
    IconData? icon,
    bool showDot = false,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: const Color(0xFFCF1322),
      backgroundColor: AntColors.errorBg,
      borderColor: AntColors.errorBorder,
      icon: icon,
      showDot: showDot,
      onTap: onTap,
    );
  }

  /// Purple / Geek
  factory AntTag.purple({
    required String text,
    IconData? icon,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: AntColors.purple,
      backgroundColor: AntColors.purpleBg,
      borderColor: AntColors.purpleBorder,
      icon: icon,
      onTap: onTap,
    );
  }

  /// Default (Neutral Grey)
  factory AntTag.defaultTag({
    required String text,
    IconData? icon,
    VoidCallback? onTap,
  }) {
    return AntTag(
      text: text,
      textColor: AntColors.textSecondary,
      backgroundColor: AntColors.bgMuted,
      borderColor: AntColors.border,
      icon: icon,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content = Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4.r),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showDot) ...[
            Container(
              width: 6.r,
              height: 6.r,
              margin: EdgeInsets.only(right: 6.w),
              decoration: BoxDecoration(
                color: textColor,
                shape: BoxShape.circle,
              ),
            ),
          ] else if (icon != null) ...[
            Icon(icon, size: 12.sp, color: textColor),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: textColor,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return AntTapFeedback(
        onTap: onTap,
        child: content,
      );
    }
    return content;
  }
}

/// Ant Design Pulsing Dot for Live Tracking / In Progress Status
class AntPulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const AntPulseDot({
    super.key,
    this.color = AntColors.primary,
    this.size = 8.0,
  });

  @override
  State<AntPulseDot> createState() => _AntPulseDotState();
}

class _AntPulseDotState extends State<AntPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.8, end: 1.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size.r * _animation.value,
              height: widget.size.r * _animation.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: (2.0 - _animation.value).clamp(0.1, 0.45)),
              ),
            ),
            Container(
              width: widget.size.r,
              height: widget.size.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tactile Micro-interaction: scales down slightly on press and springs back
class AntTapFeedback extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  const AntTapFeedback({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.97,
  });

  @override
  State<AntTapFeedback> createState() => _AntTapFeedbackState();
}

class _AntTapFeedbackState extends State<AntTapFeedback> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Ant Design Button with Primary, Default, Dashed, and Danger Variants
class AntButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDashed;
  final bool isDanger;
  final bool isFullWidth;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry? padding;

  const AntButton({
    super.key,
    required this.text,
    this.icon,
    this.onPressed,
    this.isPrimary = true,
    this.isDashed = false,
    this.isDanger = false,
    this.isFullWidth = false,
    this.height = 38.0,
    this.fontSize = 13.0,
    this.padding,
  });

  factory AntButton.primary({
    required String text,
    IconData? icon,
    VoidCallback? onPressed,
    bool isFullWidth = false,
    double height = 38.0,
  }) {
    return AntButton(
      text: text,
      icon: icon,
      onPressed: onPressed,
      isPrimary: true,
      isFullWidth: isFullWidth,
      height: height,
    );
  }

  factory AntButton.dashed({
    required String text,
    IconData? icon,
    VoidCallback? onPressed,
    bool isFullWidth = false,
    double height = 36.0,
  }) {
    return AntButton(
      text: text,
      icon: icon,
      onPressed: onPressed,
      isPrimary: false,
      isDashed: true,
      isFullWidth: isFullWidth,
      height: height,
    );
  }

  factory AntButton.danger({
    required String text,
    IconData? icon,
    VoidCallback? onPressed,
    bool isFullWidth = false,
    double height = 38.0,
  }) {
    return AntButton(
      text: text,
      icon: icon,
      onPressed: onPressed,
      isPrimary: false,
      isDanger: true,
      isFullWidth: isFullWidth,
      height: height,
    );
  }

  factory AntButton.defaultBtn({
    required String text,
    IconData? icon,
    VoidCallback? onPressed,
    bool isFullWidth = false,
    double height = 38.0,
  }) {
    return AntButton(
      text: text,
      icon: icon,
      onPressed: onPressed,
      isPrimary: false,
      isFullWidth: isFullWidth,
      height: height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEnabled = onPressed != null;

    Color bg;
    Color fg;
    Color border;

    if (!isEnabled) {
      bg = isDark ? const Color(0xFF334155) : const Color(0xFFF5F5F5);
      fg = isDark ? Colors.grey[500]! : AntColors.textQuaternary;
      border = isDark ? const Color(0xFF475569) : AntColors.border;
    } else if (isPrimary) {
      bg = AntColors.primary;
      fg = Colors.white;
      border = AntColors.primary;
    } else if (isDanger) {
      bg = isDark ? const Color(0xFF3F1D1D) : AntColors.errorBg;
      fg = AntColors.error;
      border = AntColors.errorBorder;
    } else if (isDashed) {
      bg = isDark ? const Color(0xFF1E293B) : Colors.white;
      fg = AntColors.primary;
      border = AntColors.primaryBorder;
    } else {
      bg = isDark ? const Color(0xFF1E293B) : Colors.white;
      fg = isDark ? Colors.white : AntColors.textPrimary;
      border = isDark ? const Color(0xFF475569) : AntColors.border;
    }

    Widget content = Container(
      constraints: BoxConstraints(minHeight: height.h),
      padding: padding ?? EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: border, width: isDashed ? 1.2 : 1),
        boxShadow: isPrimary && isEnabled
            ? [
                BoxShadow(
                  color: AntColors.primary.withValues(alpha: 0.22),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: (fontSize + 2).sp, color: fg),
            SizedBox(width: 6.w),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize.sp,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );

    if (isFullWidth) {
      content = SizedBox(width: double.infinity, child: content);
    }

    return AntTapFeedback(
      onTap: isEnabled ? onPressed : null,
      child: content,
    );
  }
}

/// Ant Design Animated Steps Stepper Component
class AntSteps extends StatelessWidget {
  final List<String> steps;
  final int currentStep;
  final ValueChanged<int>? onStepTapped;

  const AntSteps({
    super.key,
    required this.steps,
    required this.currentStep,
    this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: List.generate(steps.length, (index) {
            final isCompleted = index < currentStep;
            final isCurrent = index == currentStep;

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onStepTapped != null ? () => onStepTapped!(index) : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        // Left connecting line
                        Expanded(
                          child: index == 0
                              ? const SizedBox()
                              : AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOutCubic,
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: isCompleted || isCurrent
                                        ? AntColors.primary
                                        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                        ),
                        // Circle Indicator with animated pulse on active step
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          width: 30.r,
                          height: 30.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompleted
                                ? AntColors.primaryBg
                                : isCurrent
                                    ? AntColors.primary
                                    : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)),
                            border: Border.all(
                              color: isCompleted || isCurrent
                                  ? AntColors.primary
                                  : (isDark ? const Color(0xFF475569) : AntColors.border),
                              width: isCurrent ? 2 : 1.5,
                            ),
                            boxShadow: isCurrent
                                ? [
                                    BoxShadow(
                                      color: AntColors.primary.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: isCompleted
                                  ? Icon(
                                      Icons.check_rounded,
                                      key: const ValueKey('completed'),
                                      size: 16.sp,
                                      color: AntColors.primary,
                                    )
                                  : Text(
                                      '${index + 1}',
                                      key: ValueKey('step-$index'),
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.bold,
                                        color: isCurrent
                                            ? Colors.white
                                            : (isDark ? Colors.grey[400] : AntColors.textSecondary),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        // Right connecting line
                        Expanded(
                          child: index == steps.length - 1
                              ? const SizedBox()
                              : AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOutCubic,
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: index < currentStep
                                        ? AntColors.primary
                                        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                        color: isCurrent
                            ? AntColors.primary
                            : (isDark ? Colors.grey[400] : AntColors.textSecondary),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: Text(steps[index], textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Ant Design Card with clean header, badge, and animated expand/collapse body
class AntCard extends StatelessWidget {
  final Widget child;
  final String? title;
  final IconData? icon;
  final Widget? extra;
  final EdgeInsetsGeometry? padding;
  final bool isExpanded;
  final VoidCallback? onToggle;

  const AntCard({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.extra,
    this.padding,
    this.isExpanded = true,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE5E7EB),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(8.r),
                bottom: isExpanded ? Radius.zero : Radius.circular(8.r),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18.sp, color: AntColors.primary),
                      SizedBox(width: 8.w),
                    ],
                    Expanded(
                      child: Text(
                        title!,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AntColors.textPrimary,
                        ),
                      ),
                    ),
                    if (extra != null) ...[
                      extra!,
                      SizedBox(width: 8.w),
                    ],
                    if (onToggle != null) ...[
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20.sp,
                          color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isExpanded)
              Divider(
                height: 1,
                thickness: 1,
                color: isDark ? const Color(0xFF334155) : const Color(0xFFF0F0F0),
              ),
          ],
          AnimatedCrossFade(
            firstChild: Padding(
              padding: padding ?? EdgeInsets.all(16.r),
              child: child,
            ),
            secondChild: const SizedBox.shrink(),
            crossFadeState: isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 250),
            sizeCurve: Curves.easeInOutCubic,
          ),
        ],
      ),
    );
  }
}

/// Ant Design Form Input Decoration Helper
class AntInputDecoration {
  static InputDecoration standard({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool isDark = false,
    bool isDense = true,
  }) {
    return InputDecoration(
      isDense: isDense,
      contentPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
      hintText: hintText,
      hintStyle: TextStyle(
        fontSize: 11.5.sp,
        color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? const Color(0xFF334155) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.r),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF475569) : AntColors.border,
          width: 1,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.r),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF475569) : AntColors.border,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.r),
        borderSide: const BorderSide(
          color: AntColors.primary,
          width: 1.5,
        ),
      ),
    );
  }
}
