import 'package:flutter/material.dart';
import 'dart:math' as math;

class EnhancedFlipCard extends StatefulWidget {
  final String frontContent;
  final String backContent;
  final VoidCallback? onFlip;
  final bool autoFlip;

  const EnhancedFlipCard({
    super.key,
    required this.frontContent,
    required this.backContent,
    this.onFlip,
    this.autoFlip = false,
  });

  @override
  State<EnhancedFlipCard> createState() => _EnhancedFlipCardState();
}

class _EnhancedFlipCardState extends State<EnhancedFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _showBack = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_showBack) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    _showBack = !_showBack;
    widget.onFlip?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF192331) : const Color(0xFFFFFFFF);
    final borderColor =
        isDark ? const Color(0xFF283342) : const Color(0xFFE2E8F0);

    return GestureDetector(
      onTap: _toggleFlip,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _animation.value * math.pi;
          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle);

          final isFrontVisible = angle < math.pi / 2;

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDark ? 0.4 : 0.1,
                    ),
                    offset: const Offset(0, 8),
                    blurRadius: 24,
                    spreadRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDark ? 0.2 : 0.05,
                    ),
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    // Front side
                    if (isFrontVisible)
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(0),
                        child: _buildCardContent(
                          context,
                          widget.frontContent,
                          'Front',
                          isDark,
                        ),
                      ),
                    // Back side
                    if (!isFrontVisible)
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _buildCardContent(
                          context,
                          widget.backContent,
                          'Back',
                          isDark,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCardContent(
    BuildContext context,
    String content,
    String label,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: (isDark
                      ? const Color(0xFFA8B3C2)
                      : const Color(0xFF475569))
                  .withValues(alpha: 0.7),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                content,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.6,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap to flip',
            style: TextStyle(
              fontSize: 11,
              color: (isDark
                      ? const Color(0xFFA8B3C2)
                      : const Color(0xFF475569))
                  .withValues(alpha: 0.5),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
