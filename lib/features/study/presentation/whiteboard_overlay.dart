import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';

class WhiteboardStroke {
  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  const WhiteboardStroke({
    required this.points,
    required this.color,
    this.strokeWidth = 3.5,
  });
}

class WhiteboardOverlay extends StatefulWidget {
  final VoidCallback onClose;

  const WhiteboardOverlay({super.key, required this.onClose});

  @override
  State<WhiteboardOverlay> createState() => WhiteboardOverlayState();
}

class WhiteboardOverlayState extends State<WhiteboardOverlay> {
  final List<WhiteboardStroke> _strokes = [];
  List<Offset> _activePoints = [];
  late Color _selectedColor = AppColors.primary;

  static List<Color> get _palette => [
    AppColors.primary,
    AppColors.accent,
    AppColors.tactileYellow,
    AppColors.tactileRed,
  ];

  void clear() {
    if (_strokes.isEmpty && _activePoints.isEmpty) return;
    setState(() {
      _strokes.clear();
      _activePoints = [];
    });
  }

  void undo() {
    if (_strokes.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _strokes.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                setState(() {
                  _activePoints = [details.localPosition];
                });
              },
              onPanUpdate: (details) {
                setState(() {
                  _activePoints = [..._activePoints, details.localPosition];
                });
              },
              onPanEnd: (_) {
                if (_activePoints.isNotEmpty) {
                  setState(() {
                    _strokes.add(
                      WhiteboardStroke(
                        points: List.of(_activePoints),
                        color: _selectedColor,
                      ),
                    );
                    _activePoints = [];
                  });
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _selectedColor.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: CustomPaint(
                  painter: _WhiteboardPainter(
                    strokes: _strokes,
                    activePoints: _activePoints,
                    activeColor: _selectedColor,
                  ),
                ),
              ),
            ),
          ),

          // Compact floating toolbar
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xEE0F1A1F)
                    : const Color(0xEEFFFFFF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final color in _palette)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedColor = color);
                      },
                      child: Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == color
                                ? (isDark ? Colors.white : Colors.black87)
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    tooltip: l10n.tr('st_wb_undo'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: _strokes.isEmpty ? null : undo,
                  ),
                  IconButton(
                    icon: const Icon(Icons.cleaning_services_rounded, size: 17),
                    tooltip: l10n.tr('st_wb_clear'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: (_strokes.isEmpty && _activePoints.isEmpty)
                        ? null
                        : clear,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    tooltip: l10n.tr('st_wb_close'),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
          ),

          if (_strokes.isEmpty && _activePoints.isEmpty)
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      l10n.tr('st_wb_hint'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  final List<WhiteboardStroke> strokes;
  final List<Offset> activePoints;
  final Color activeColor;

  const _WhiteboardPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke.points, stroke.color, stroke.strokeWidth);
    }
    if (activePoints.isNotEmpty) {
      _drawStroke(canvas, activePoints, activeColor, 3.5);
    }
  }

  void _drawStroke(
    Canvas canvas,
    List<Offset> points,
    Color color,
    double width,
  ) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (points.length == 1) {
      canvas.drawCircle(points.first, width / 2, paint..style = PaintingStyle.fill);
      return;
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) {
    return true;
  }
}
