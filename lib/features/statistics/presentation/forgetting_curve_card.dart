import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/settings/presentation/premium_upgrade_dialog.dart';
import 'package:recall/features/statistics/domain/forgetting_curve_model.dart';

class ForgettingCurveCard extends StatelessWidget {
  final ForgettingCurveAnalysis? analysis;
  final bool isPremium;
  final bool isDark;

  const ForgettingCurveCard({
    super.key,
    required this.analysis,
    required this.isPremium,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return TactileCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.psychology_alt_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('fc_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l10n.tr('fc_entry_sub'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  l10n.tr('common_pro'),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF041E15),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!isPremium)
            _buildLockedPreview(context, l10n)
          else if (analysis == null || analysis!.analyzedCardsCount == 0)
            _buildEmptyState(l10n)
          else
            _buildFullAnalysis(context, l10n, analysis!),
        ],
      ),
    );
  }

  Widget _buildLockedPreview(BuildContext context, AppLocalizations l10n) {
    final samplePoints = List<ForgettingCurvePoint>.generate(31, (day) {
      final r = ForgettingCurveAnalysis.retentionAt(
        elapsedDays: day.toDouble(),
        stabilityDays: 10.0,
      );
      return ForgettingCurvePoint(
        dayOffset: day,
        personalRetention: r,
        standardRetention: r,
      );
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
                child: Opacity(
                  opacity: 0.45,
                  child: Container(
                    height: 130,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF102027)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: CustomPaint(
                      size: const Size(double.infinity, 106),
                      painter: _ForgettingCurveChartPainter(
                        points: samplePoints,
                        showStandardComparison: false,
                        primaryColor: AppColors.primary,
                        gridColor: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkSurface : Colors.white)
                      .withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr('fc_locked_title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.tr('fc_locked_desc'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TactileButton.emeraldNeon(
          height: 44,
          isCompact: true,
          icon: Icons.workspace_premium_rounded,
          text: l10n.tr('fc_upgrade_btn'),
          onPressed: () => PremiumUpgradeDialog.show(context),
        ),
      ],
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF102027) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        l10n.tr('fc_empty'),
        style: TextStyle(
          fontSize: 12,
          height: 1.4,
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        ),
      ),
    );
  }

  Widget _buildFullAnalysis(
    BuildContext context,
    AppLocalizations l10n,
    ForgettingCurveAnalysis data,
  ) {
    final avgPct = (data.averageCurrentRetention * 100).toStringAsFixed(0);
    final retentionColor = data.averageCurrentRetention >= 0.85
        ? AppColors.tactileGreen
        : (data.averageCurrentRetention >= 0.70
              ? AppColors.tactileOrange
              : AppColors.error);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 3 Key Metrics Strip
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF102027) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildMetricCell(
                  label: l10n.tr('fc_avg_now'),
                  value: '$avgPct%',
                  valueColor: retentionColor,
                ),
              ),
              _buildDivider(),
              Expanded(
                child: _buildMetricCell(
                  label: l10n.tr('fc_at_risk'),
                  value: '${data.atRiskCount}',
                  valueColor: data.atRiskCount > 0
                      ? AppColors.error
                      : AppColors.tactileGreen,
                ),
              ),
              _buildDivider(),
              Expanded(
                child: _buildMetricCell(
                  label: l10n.tr('fc_fading_7d'),
                  value: '${data.fadingIn7DaysCount}',
                  valueColor: data.fadingIn7DaysCount > 0
                      ? AppColors.tactileOrange
                      : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 30-Day Retention Forecast Curve
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.tr('fc_projection_title'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              l10n.tr('fc_target_line'),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.tactileOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          l10n.tr('fc_projection_sub'),
          style: TextStyle(
            fontSize: 10.5,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('100%', style: _axisStyle()),
                const SizedBox(height: 36),
                Text('50%', style: _axisStyle()),
                const SizedBox(height: 36),
                Text('0%', style: _axisStyle()),
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 120,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _ForgettingCurveChartPainter(
                        points: data.projection30Days,
                        showStandardComparison: data.hasPersonalCalibration,
                        primaryColor: AppColors.primary,
                        gridColor: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.tr('fc_axis_today'), style: _axisStyle()),
                      Text(
                        l10n.tr('fc_axis_day', {'n': 15}),
                        style: _axisStyle(),
                      ),
                      Text(
                        l10n.tr('fc_axis_day', {'n': 30}),
                        style: _axisStyle(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Personal Calibration Box
        _buildCalibrationBox(l10n, data),

        // 4. Interval Buckets
        if (data.intervalBuckets.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            l10n.tr('fc_buckets_title'),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...data.intervalBuckets.map((b) => _buildBucketRow(l10n, b)),
        ],

        // 5. Weakest Cards
        if (data.weakestCards.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            l10n.tr('fc_weakest_title'),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...data.weakestCards.map((c) => _buildWeakestCardRow(l10n, c)),
        ],
      ],
    );
  }

  TextStyle _axisStyle() => TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w600,
    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
  );

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 30,
      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
    );
  }

  Widget _buildMetricCell({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCalibrationBox(
    AppLocalizations l10n,
    ForgettingCurveAnalysis data,
  ) {
    final String message;
    final Color accent;
    final IconData icon;

    if (!data.hasPersonalCalibration) {
      message = l10n.tr('fc_calib_need_data', {
        'n': ForgettingCurveAnalysis.minCalibrationReviews,
        'cur': data.repeatReviewsAnalyzed,
      });
      accent = AppColors.tactileBlue;
      icon = Icons.tune_rounded;
    } else if (data.personalStabilityMultiplier >= 1.12) {
      message = l10n.tr('fc_calib_slower', {
        'x': data.personalStabilityMultiplier.toStringAsFixed(2),
      });
      accent = AppColors.tactileGreen;
      icon = Icons.trending_up_rounded;
    } else if (data.personalStabilityMultiplier <= 0.88) {
      message = l10n.tr('fc_calib_faster', {
        'x': (1.0 / data.personalStabilityMultiplier).toStringAsFixed(2),
      });
      accent = AppColors.tactileOrange;
      icon = Icons.speed_rounded;
    } else {
      message = l10n.tr('fc_calib_normal');
      accent = AppColors.primary;
      icon = Icons.verified_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('fc_calib_title'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBucketRow(
    AppLocalizations l10n,
    IntervalRetentionBucket bucket,
  ) {
    final pct = (bucket.recallRate * 100).round();
    final barColor = bucket.recallRate >= 0.85
        ? AppColors.tactileGreen
        : (bucket.recallRate >= 0.70
              ? AppColors.tactileOrange
              : AppColors.error);

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(
              l10n.tr('fc_bucket_range', {'range': bucket.rangeKey}),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: bucket.recallRate,
                minHeight: 7,
                backgroundColor: isDark
                    ? const Color(0xFF142128)
                    : const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: Text(
              '$pct% (${l10n.tr('fc_bucket_reviews', {'n': bucket.totalReviews})})',
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: barColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeakestCardRow(AppLocalizations l10n, AtRiskCard card) {
    final pct = (card.retention * 100).round();
    final color = card.retention < 0.70
        ? AppColors.error
        : (card.retention < 0.85
              ? AppColors.tactileOrange
              : AppColors.tactileGreen);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF102027) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$pct%',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              card.front.replaceAll('\n', ' ').trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n.tr('fc_days_ago', {'n': card.daysSinceReview}),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextMuted
                  : AppColors.lightTextMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgettingCurveChartPainter extends CustomPainter {
  final List<ForgettingCurvePoint> points;
  final bool showStandardComparison;
  final Color primaryColor;
  final Color gridColor;

  _ForgettingCurveChartPainter({
    required this.points,
    required this.showStandardComparison,
    required this.primaryColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;

    // Horizontal grid lines at 0%, 50%, 100%
    for (final yFrac in [0.0, 0.5, 1.0]) {
      final y = size.height * yFrac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Target 90% dashed line
    final targetY = size.height * (1.0 - 0.90);
    final targetPaint = Paint()
      ..color = AppColors.tactileOrange.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, targetY),
        Offset((x + dashWidth).clamp(0, size.width), targetY),
        targetPaint,
      );
      x += dashWidth + dashSpace;
    }

    final maxDay = (points.length - 1).toDouble();

    Offset pointAt(int index, double retention) {
      final px = (index / maxDay) * size.width;
      final py = size.height * (1.0 - retention.clamp(0.0, 1.0));
      return Offset(px, py);
    }

    // Standard FSRS comparison curve (subtle) when personal calibration is active
    if (showStandardComparison) {
      final stdPath = Path();
      for (var i = 0; i < points.length; i++) {
        final p = pointAt(i, points[i].standardRetention);
        if (i == 0) {
          stdPath.moveTo(p.dx, p.dy);
        } else {
          stdPath.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        stdPath,
        Paint()
          ..color = gridColor.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Personal curve path + gradient fill
    final linePath = Path();
    final fillPath = Path();
    for (var i = 0; i < points.length; i++) {
      final p = pointAt(i, points[i].personalRetention);
      if (i == 0) {
        linePath.moveTo(p.dx, p.dy);
        fillPath.moveTo(p.dx, size.height);
        fillPath.lineTo(p.dx, p.dy);
      } else {
        linePath.lineTo(p.dx, p.dy);
        fillPath.lineTo(p.dx, p.dy);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            primaryColor.withValues(alpha: 0.28),
            primaryColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = primaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // End-point dots (today & day 30)
    final firstPt = pointAt(0, points.first.personalRetention);
    final lastPt = pointAt(points.length - 1, points.last.personalRetention);
    final dotPaint = Paint()..color = primaryColor;
    canvas.drawCircle(firstPt, 3.5, dotPaint);
    canvas.drawCircle(lastPt, 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _ForgettingCurveChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.showStandardComparison != showStandardComparison ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.gridColor != gridColor;
  }
}
