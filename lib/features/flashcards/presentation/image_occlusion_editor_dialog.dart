import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/tactile_button.dart';

class OcclusionRect {
  final double x;
  final double y;
  final double w;
  final double h;

  const OcclusionRect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  String serialize() =>
      '${x.toStringAsFixed(3)},${y.toStringAsFixed(3)},${w.toStringAsFixed(3)},${h.toStringAsFixed(3)}';

  static List<OcclusionRect> parseAlt(String? alt) {
    if (alt == null || !alt.startsWith('occlusion:')) return const [];
    final raw = alt.substring('occlusion:'.length).trim();
    if (raw.isEmpty) return const [];

    final rects = <OcclusionRect>[];
    for (final chunk in raw.split(';')) {
      final parts = chunk.split(',');
      if (parts.length != 4) continue;
      final x = double.tryParse(parts[0]);
      final y = double.tryParse(parts[1]);
      final w = double.tryParse(parts[2]);
      final h = double.tryParse(parts[3]);
      if (x != null && y != null && w != null && h != null && w > 0 && h > 0) {
        rects.add(
          OcclusionRect(
            x: x.clamp(0.0, 1.0),
            y: y.clamp(0.0, 1.0),
            w: w.clamp(0.01, 1.0),
            h: h.clamp(0.01, 1.0),
          ),
        );
      }
    }
    return rects;
  }

  static String formatAlt(List<OcclusionRect> rects) {
    if (rects.isEmpty) return 'Foto';
    return 'occlusion:${rects.map((r) => r.serialize()).join(';')}';
  }
}

class ImageOcclusionEditorDialog extends StatefulWidget {
  final String imagePath;
  final List<OcclusionRect> initialRects;

  const ImageOcclusionEditorDialog({
    super.key,
    required this.imagePath,
    required this.initialRects,
  });

  static Future<List<OcclusionRect>?> show(
    BuildContext context, {
    required String imagePath,
    required List<OcclusionRect> initialRects,
  }) {
    return showDialog<List<OcclusionRect>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ImageOcclusionEditorDialog(
        imagePath: imagePath,
        initialRects: initialRects,
      ),
    );
  }

  @override
  State<ImageOcclusionEditorDialog> createState() =>
      _ImageOcclusionEditorDialogState();
}

class _ImageOcclusionEditorDialogState
    extends State<ImageOcclusionEditorDialog> {
  late List<OcclusionRect> _rects;
  Offset? _dragStart;
  Offset? _dragCurrent;

  @override
  void initState() {
    super.initState();
    _rects = List<OcclusionRect>.from(widget.initialRects);
  }

  OcclusionRect? _buildDraftRect(double maxWidth, double maxHeight) {
    if (_dragStart == null || _dragCurrent == null) return null;
    if (maxWidth <= 0 || maxHeight <= 0) return null;

    final left = (_dragStart!.dx < _dragCurrent!.dx
            ? _dragStart!.dx
            : _dragCurrent!.dx)
        .clamp(0.0, maxWidth);
    final top = (_dragStart!.dy < _dragCurrent!.dy
            ? _dragStart!.dy
            : _dragCurrent!.dy)
        .clamp(0.0, maxHeight);
    final right = (_dragStart!.dx > _dragCurrent!.dx
            ? _dragStart!.dx
            : _dragCurrent!.dx)
        .clamp(0.0, maxWidth);
    final bottom = (_dragStart!.dy > _dragCurrent!.dy
            ? _dragStart!.dy
            : _dragCurrent!.dy)
        .clamp(0.0, maxHeight);

    final w = (right - left) / maxWidth;
    final h = (bottom - top) / maxHeight;
    if (w < 0.03 || h < 0.03) return null;

    return OcclusionRect(
      x: left / maxWidth,
      y: top / maxHeight,
      w: w,
      h: h,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNetwork =
        widget.imagePath.startsWith('http://') ||
        widget.imagePath.startsWith('https://');

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.crop_free_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.tr('st_occ_title'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              l10n.tr('st_occ_instruction'),
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 12),

            // Interactive Canvas
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  color: Colors.black,
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxW = constraints.maxWidth;
                      final maxH = constraints.maxHeight;
                      final draft = _buildDraftRect(maxW, maxH);

                      return GestureDetector(
                        onPanStart: (details) {
                          setState(() {
                            _dragStart = details.localPosition;
                            _dragCurrent = details.localPosition;
                          });
                        },
                        onPanUpdate: (details) {
                          setState(() {
                            _dragCurrent = details.localPosition;
                          });
                        },
                        onPanEnd: (_) {
                          final rect = _buildDraftRect(maxW, maxH);
                          setState(() {
                            if (rect != null) {
                              _rects.add(rect);
                              HapticFeedback.lightImpact();
                            }
                            _dragStart = null;
                            _dragCurrent = null;
                          });
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            isNetwork
                                ? Image.network(
                                    widget.imagePath,
                                    fit: BoxFit.fill,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: Colors.white,
                                      ),
                                    ),
                                  )
                                : Image.file(
                                    File(widget.imagePath),
                                    fit: BoxFit.fill,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                            for (int i = 0; i < _rects.length; i++)
                              Positioned(
                                left: _rects[i].x * maxW,
                                top: _rects[i].y * maxH,
                                width: _rects[i].w * maxW,
                                height: _rects[i].h * maxH,
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _rects.removeAt(i));
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.88,
                                      ),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Padding(
                                          padding: const EdgeInsets.all(2),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '#${i + 1}',
                                                style: const TextStyle(
                                                  color: Color(0xFF041E15),
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(
                                                Icons.close_rounded,
                                                size: 12,
                                                color: Color(0xFF041E15),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (draft != null)
                              Positioned(
                                left: draft.x * maxW,
                                top: draft.y * maxH,
                                width: draft.w * maxW,
                                height: draft.h * maxH,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.tactileYellow.withValues(
                                      alpha: 0.65,
                                    ),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _rects.isEmpty
                      ? null
                      : () => setState(() => _rects.clear()),
                  child: Text(l10n.tr('st_occ_clear_all')),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TactileButton.neutral(
                          height: 40,
                          isCompact: true,
                          onPressed: () => Navigator.pop(context),
                          text: l10n.cancel,
                        ),
                        const SizedBox(width: 8),
                        TactileButton.green(
                          height: 40,
                          isCompact: true,
                          onPressed: () => Navigator.pop(context, _rects),
                          icon: Icons.check_rounded,
                          text: l10n.tr('st_occ_save_count', {
                            'n': _rects.length,
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
