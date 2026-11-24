class AchievementBadge {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final bool isUnlocked;
  final double progress; // 0.0 to 1.0
  final String progressLabel;

  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.isUnlocked,
    required this.progress,
    required this.progressLabel,
  });
}
