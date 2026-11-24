import 'package:flutter/material.dart';
import 'package:recall/core/theme/app_colors.dart';

class AppWallpaperBackground extends StatelessWidget {
  final Widget child;

  const AppWallpaperBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTwilight = isDark && AppColors.isTwilight;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          isTwilight
              ? 'image/wallpaper/wallpaper-mode-sore.webp'
              : (isDark
                    ? 'image/wallpaper/wallpaper-mode-malam.jpg'
                    : 'image/wallpaper/wallpaper-mode-terang.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          gaplessPlayback: true,
        ),
        ColoredBox(
          color: isTwilight
              ? const Color(0xFF1A1026).withValues(alpha: 0.14)
              : (isDark
                    ? const Color(0xFF07121A).withValues(alpha: 0.16)
                    : Colors.transparent),
        ),
        child,
      ],
    );
  }
}
