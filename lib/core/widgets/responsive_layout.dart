import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared responsive layout helpers across compact phones, landscape viewports,
/// and tablets/foldables.
class ResponsiveLayout {
  const ResponsiveLayout._();

  static bool isCompactPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 360;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 640;

  /// Horizontal page padding scaled to device width.
  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 8,
    double bottom = 32,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width < 350 ? 12.0 : (width >= 640 ? 24.0 : 16.0);
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  /// Safe dialog height accounting for short landscape heights and on-screen keyboard.
  static double dialogHeight(
    BuildContext context, {
    double ratio = 0.82,
    double minHeight = 440.0,
    double maxHeight = 680.0,
  }) {
    final size = MediaQuery.sizeOf(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = math.max(240.0, size.height - bottomInset - 36.0);
    final effectiveMin = math.min(minHeight, availableHeight);
    final effectiveMax = math.max(
      effectiveMin,
      math.min(maxHeight, availableHeight),
    );
    return (size.height * ratio).clamp(effectiveMin, effectiveMax);
  }

  /// Responsive deck grid delegate adapting column count and card aspect ratio.
  static SliverGridDelegateWithFixedCrossAxisCount deckGridDelegate(
    double availableWidth,
  ) {
    final int crossAxisCount;
    final double childAspectRatio;
    if (availableWidth >= 960) {
      crossAxisCount = 4;
      childAspectRatio = 0.74;
    } else if (availableWidth >= 640) {
      crossAxisCount = 3;
      childAspectRatio = 0.74;
    } else if (availableWidth < 345) {
      crossAxisCount = 2;
      childAspectRatio = 0.65;
    } else {
      crossAxisCount = 2;
      childAspectRatio = 0.72;
    }

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 10,
      mainAxisSpacing: 12,
      childAspectRatio: childAspectRatio,
    );
  }
}

/// Centers content horizontally on wide viewports/tablets while preserving full
/// width on phones.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 780,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
