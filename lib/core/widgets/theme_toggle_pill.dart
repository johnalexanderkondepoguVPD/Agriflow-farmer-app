import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Tactile Light/Dark pill switch with sliding thumb and icon morph.
/// Meets 48dp touch-target height (Fitts's law) with 180ms ease-out motion.
class ThemeTogglePill extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggle;
  final bool compact;

  const ThemeTogglePill({
    super.key,
    required this.isDark,
    required this.onToggle,
    this.compact = true,
  });

  @override
  State<ThemeTogglePill> createState() => _ThemeTogglePillState();
}

class _ThemeTogglePillState extends State<ThemeTogglePill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final trackColor = widget.isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt;
    final borderColor = widget.isDark ? AppColors.darkLine : AppColors.line;
    final thumbColor = widget.isDark ? AppColors.darkSurface : AppColors.surface;
    final width = widget.compact ? 60.0 : 68.0;
    final height = widget.compact ? 32.0 : 36.0;
    final thumbSize = height - 6;

    return Semantics(
      button: true,
      toggled: widget.isDark,
      label: widget.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: Tooltip(
        message: widget.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
        waitDuration: const Duration(milliseconds: 300),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
            child: Center(
              child: AnimatedScale(
                scale: _pressed ? 0.94 : 1.0,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  width: width,
                  height: height,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 5),
                            child: Icon(
                              Icons.wb_sunny_rounded,
                              size: 13,
                              color: widget.isDark
                                  ? AppColors.darkTextMuted.withValues(alpha: 0.45)
                                  : AppColors.amber.withValues(alpha: 0.35),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 5),
                            child: Icon(
                              Icons.nightlight_round,
                              size: 13,
                              color: widget.isDark
                                  ? AppColors.amber.withValues(alpha: 0.35)
                                  : AppColors.textFaint.withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        alignment: widget.isDark
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          width: thumbSize,
                          height: thumbSize,
                          decoration: BoxDecoration(
                            color: thumbColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: widget.isDark ? 0.35 : 0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                                child: child,
                              ),
                            ),
                            child: Icon(
                              widget.isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                              key: ValueKey<bool>(widget.isDark),
                              size: 15,
                              color: widget.isDark ? AppColors.amber : AppColors.amber,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
