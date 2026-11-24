import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';

/// Custom animated transfer indicator for Deck Export and Import operations.
class DeckTransferAnimationWidget extends StatefulWidget {
  final bool isExport;
  final String label;
  final String? sublabel;

  const DeckTransferAnimationWidget({
    super.key,
    required this.isExport,
    required this.label,
    this.sublabel,
  });

  @override
  State<DeckTransferAnimationWidget> createState() =>
      _DeckTransferAnimationWidgetState();
}

class _DeckTransferAnimationWidgetState
    extends State<DeckTransferAnimationWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor =
        widget.isExport ? AppColors.primary : const Color(0xFF00C7FF);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final destPulse = 1.0 + (0.08 * (1 - ((t - 0.85).abs() * 3).clamp(0.0, 1.0)));

              return Row(
                children: [
                  // Source Node
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.isExport
                          ? Icons.style_rounded
                          : Icons.folder_zip_rounded,
                      color: accentColor,
                      size: 22,
                    ),
                  ),

                  // Animated Sliding Cards Track
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final trackWidth = constraints.maxWidth;
                          return Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              Positioned.fill(
                                child: Center(
                                  child: Container(
                                    height: 2.5,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      gradient: LinearGradient(
                                        colors: [
                                          accentColor.withValues(alpha: 0.18),
                                          accentColor.withValues(alpha: 0.7),
                                          accentColor.withValues(alpha: 0.18),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              for (int i = 0; i < 3; i++)
                                _buildMovingCard(
                                  progress: (t + (i / 3.0)) % 1.0,
                                  trackWidth: trackWidth,
                                  color: accentColor,
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  // Destination Node with subtle receive pulse
                  Transform.scale(
                    scale: destPulse,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        widget.isExport
                            ? Icons.inventory_2_rounded
                            : Icons.library_books_rounded,
                        color: accentColor,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF132A1E),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.sublabel ??
                (widget.isExport
                    ? AppLocalizations.of(context).tr('dk_transfer_export_sub')
                    : AppLocalizations.of(
                        context,
                      ).tr('dk_transfer_import_sub')),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovingCard({
    required double progress,
    required double trackWidth,
    required Color color,
  }) {
    final usableWidth = (trackWidth - 30).clamp(20.0, 400.0);
    final left = 6.0 + (usableWidth * progress);
    final opacity = progress < 0.15
        ? (progress / 0.15)
        : (progress > 0.85 ? ((1.0 - progress) / 0.15) : 1.0);
    final scale = 0.78 + (0.28 * (1.0 - ((progress - 0.5).abs() * 2)));

    return Positioned(
      left: left,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: scale.clamp(0.75, 1.1),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 6,
                ),
              ],
            ),
            child: const Icon(
              Icons.credit_card_rounded,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
