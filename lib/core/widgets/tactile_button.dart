import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:recall/core/theme/app_colors.dart';

/// Modern 3D Tactile Push-Button (Duolingo-inspired with physical bevel depth)
///
/// Keunggulan:
/// - Menggunakan solid bevel 3D (tidak silau / tidak ada efek neon glow berlebihan).
/// - Saat ditekan (tap down), muka tombol turun secara fisik (`translateY: +depth`)
///   dan ketebalan bevel bawah memendek sehingga terasa seperti tombol fisik nyata.
/// - Aman untuk semua layout (Row, Column, Dialog, Flex) karena tidak menggunakan
///   unbounded Stack Positioned yang bisa crash.
class TactileButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget? child;
  final String? text;
  final IconData? icon;
  final Color backgroundColor;
  final Color shadowColor; // Lapisan bawah 3D (bevel)
  final Color textColor;
  final double height;
  final double? width;
  final double borderRadius;
  final TextStyle? textStyle;
  final bool isCompact;
  final Border? border;
  final bool isOutlined;
  final double depth;

  const TactileButton({
    super.key,
    required this.onPressed,
    this.child,
    this.text,
    this.icon,
    this.backgroundColor = const Color(0xFF1CB0F6),
    this.shadowColor = const Color(0xFF1899D6),
    this.textColor = Colors.white,
    this.height = 48,
    this.width,
    this.borderRadius = 16.0,
    this.textStyle,
    this.isCompact = false,
    this.border,
    this.isOutlined = false,
    this.depth = 4.0,
  });

  /// Emerald / Cyan Neon Glow 3D (Dynamic Accent matching active palette)
  factory TactileButton.emeraldNeon({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: AppColors.primary,
      shadowColor: AppColors.tactileGreenShadow,
      textColor: const Color(0xFF041E15),
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 1. Primary Cyber Accent 3D (Theme Accent matching active palette)
  factory TactileButton.green({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: AppColors.primary,
      shadowColor: AppColors.tactileGreenShadow,
      textColor: const Color(0xFF041E15),
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 3. Outlined Accent 3D (Matte dark surface with neon accent border & text)
  factory TactileButton.outlinedGreen({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFF0B1713),
      shadowColor: const Color(0xFF04261C),
      border: Border.all(color: AppColors.primary, width: 1.5),
      textColor: AppColors.primary,
      height: height,
      width: width,
      isCompact: isCompact,
      isOutlined: true,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 2. Accent Electric Cyan 3D (Electric Cyan with Dark Blue Bevel)
  factory TactileButton.blue({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFF00D2FF), // Electric Cyber-Cyan
      shadowColor: const Color(0xFF0095B7), // Deep cyan bevel
      textColor: const Color(0xFF041E15), // High contrast deep obsidian text
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 4. Outlined Cyan 3D (Matte dark surface with electric cyan border & text)
  factory TactileButton.outlinedCyan({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFF08151D),
      shadowColor: const Color(0xFF032230),
      border: Border.all(color: const Color(0xFF00D2FF), width: 1.5),
      textColor: const Color(0xFF00D2FF),
      height: height,
      width: width,
      isCompact: isCompact,
      isOutlined: true,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 5. Orange Warning/Hard 3D
  factory TactileButton.orange({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFFFF9600),
      shadowColor: const Color(0xFFCE7900),
      textColor: Colors.white,
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 6. Red Danger/Again 3D
  factory TactileButton.red({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFFFF4B4B),
      shadowColor: const Color(0xFFD33131),
      textColor: Colors.white,
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  /// 7. Neutral Dark Slate 3D
  factory TactileButton.neutral({
    Key? key,
    required VoidCallback? onPressed,
    String? text,
    IconData? icon,
    Widget? child,
    double height = 48,
    double? width,
    bool isCompact = false,
  }) {
    return TactileButton(
      key: key,
      onPressed: onPressed,
      text: text,
      icon: icon,
      backgroundColor: const Color(0xFF1E2B33),
      shadowColor: const Color(0xFF121B21),
      textColor: const Color(0xFFE2E8F0),
      border: Border.all(color: const Color(0xFF2E3E49), width: 1.5),
      height: height,
      width: width,
      isCompact: isCompact,
      borderRadius: isCompact ? 12.0 : 16.0,
      depth: isCompact ? 3.0 : 4.0,
      child: child,
    );
  }

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed == null) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails _) {
    if (widget.onPressed == null) return;
    setState(() => _isPressed = false);
    widget.onPressed?.call();
  }

  void _onTapCancel() {
    if (widget.onPressed == null) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final depth = widget.depth;

    final baseColor = isEnabled
        ? widget.backgroundColor
        : widget.backgroundColor.withValues(alpha: 0.35);

    final bevelColor = isEnabled
        ? widget.shadowColor
        : widget.shadowColor.withValues(alpha: 0.25);

    Widget content =
        widget.child ??
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                color: widget.textColor.withValues(
                  alpha: isEnabled ? 1.0 : 0.45,
                ),
                size: widget.isCompact ? 16 : 19,
              ),
              const SizedBox(width: 7),
            ],
            if (widget.text != null)
              Flexible(
                child: Text(
                  widget.text!,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style:
                      widget.textStyle ??
                      TextStyle(
                        color: widget.textColor.withValues(
                          alpha: isEnabled ? 1.0 : 0.45,
                        ),
                        fontWeight: FontWeight.w900,
                        fontSize: widget.isCompact ? 12 : 14.5,
                        letterSpacing: 0.2,
                      ),
                ),
              ),
          ],
        );

    final totalHeight = widget.height;
    final faceHeight = totalHeight - depth;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: widget.width,
        height: totalHeight,
        child: Container(
          decoration: BoxDecoration(
            color: bevelColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          alignment: Alignment.topCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 60),
            curve: Curves.easeOutCubic,
            margin: EdgeInsets.only(top: _isPressed ? depth : 0.0),
            height: faceHeight,
            padding: EdgeInsets.symmetric(
              horizontal: widget.isCompact ? 12 : 18,
              vertical: widget.isCompact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: baseColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: widget.border,
            ),
            alignment: Alignment.center,
            child: content,
          ),
        ),
      ),
    );
  }
}
