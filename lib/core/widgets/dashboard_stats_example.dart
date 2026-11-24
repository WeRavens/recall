import 'package:flutter/material.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/enhanced_statistics_widgets.dart';
import 'package:recall/core/widgets/skeleton_loader.dart';

/// Example implementation of enhanced dashboard statistics section
/// This can be added to dashboard_screen.dart or statistics_screen.dart
class DashboardStatsSection extends StatelessWidget {
  final int totalCards;
  final int reviewedToday;
  final int currentStreak;
  final int totalReviews;
  final List<double> weeklyActivity;
  final bool isLoading;

  const DashboardStatsSection({
    super.key,
    required this.totalCards,
    required this.reviewedToday,
    required this.currentStreak,
    required this.totalReviews,
    required this.weeklyActivity,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            'Statistik Pembelajaran',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),

        // Stats Grid
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              EnhancedStatisticsCard(
                title: 'Total Kartu',
                value: totalCards.toString(),
                subtitle: 'Kartu aktif',
                accentColor: AppColors.tactileBlue,
                icon: Icons.style_rounded,
                isLoading: isLoading,
              ),
              EnhancedStatisticsCard(
                title: 'Review Hari Ini',
                value: reviewedToday.toString(),
                subtitle: 'Kartu direview',
                accentColor: AppColors.tactileOrange,
                icon: Icons.check_circle_rounded,
                isLoading: isLoading,
              ),
              EnhancedStatisticsCard(
                title: 'Streak Saat Ini',
                value: '$currentStreak Hari',
                subtitle: 'Konsistensi belajar',
                accentColor: AppColors.tactileGreen,
                icon: Icons.local_fire_department_rounded,
                isLoading: isLoading,
              ),
              EnhancedStatisticsCard(
                title: 'Total Review',
                value: totalReviews.toString(),
                subtitle: 'Sepanjang waktu',
                accentColor: AppColors.tactilePurple,
                icon: Icons.insights_rounded,
                isLoading: isLoading,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Weekly Activity Chart
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SimpleBarChart(
            values: weeklyActivity,
            labels: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
            maxValue: weeklyActivity.isEmpty
                ? 100
                : weeklyActivity.reduce((a, b) => a > b ? a : b) + 10,
            barColor: AppColors.primary,
            isLoading: isLoading,
          ),
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}

/// Example: Loading state for dashboard
class DashboardLoadingState extends StatelessWidget {
  const DashboardLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header skeleton
        Row(
          children: [
            SkeletonLoader(
              width: 60,
              height: 60,
              borderRadius: BorderRadius.circular(30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLoader(
                    width: 150,
                    height: 20,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  SkeletonLoader(
                    width: 200,
                    height: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Stats cards skeleton
        SkeletonCard(height: 150),
        const SizedBox(height: 16),

        // Deck list skeleton
        ...List.generate(
          3,
          (index) => SkeletonListItem(
            margin: const EdgeInsets.only(bottom: 12),
          ),
        ),
      ],
    );
  }
}
