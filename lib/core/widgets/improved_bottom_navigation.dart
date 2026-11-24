import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';

class ImprovedBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onNavigate;
  final List<GlobalKey?>? itemKeys;

  const ImprovedBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    this.itemKeys,
  });

  GlobalKey? _keyAt(int index) {
    final keys = itemKeys;
    if (keys == null || index < 0 || index >= keys.length) return null;
    return keys[index];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder.withValues(alpha: 0.7) : const Color(0xFFE2E8F0),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.08),
            offset: const Offset(0, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              Expanded(
                key: _keyAt(0),
                child: _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: l10n.navHome,
                  isActive: selectedIndex == 0,
                  color: AppColors.primary,
                  onTap: () => onNavigate(0),
                ),
              ),
              Expanded(
                key: _keyAt(1),
                child: _NavItem(
                  icon: Icons.style_outlined,
                  activeIcon: Icons.style_rounded,
                  label: l10n.navDecks,
                  isActive: selectedIndex == 1,
                  color: AppColors.primary,
                  onTap: () => onNavigate(1),
                ),
              ),
              Expanded(
                key: _keyAt(2),
                child: _NavItem(
                  icon: Icons.emoji_events_outlined,
                  activeIcon: Icons.emoji_events_rounded,
                  label: l10n.navLeague,
                  isActive: selectedIndex == 2,
                  color: AppColors.primary,
                  onTap: () => onNavigate(2),
                ),
              ),
              Expanded(
                key: _keyAt(3),
                child: _NavItem(
                  icon: Icons.bar_chart_rounded,
                  activeIcon: Icons.bar_chart_rounded,
                  label: l10n.navStats,
                  isActive: selectedIndex == 3,
                  color: AppColors.primary,
                  onTap: () => onNavigate(3),
                ),
              ),
              Expanded(
                key: _keyAt(4),
                child: _NavItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: l10n.navProfile,
                  isActive: selectedIndex == 4,
                  color: AppColors.primary,
                  onTap: () => onNavigate(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final Color color;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.color,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    if (widget.isActive) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(_NavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _controller.forward();
    } else if (!widget.isActive && oldWidget.isActive) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = isDark ? const Color(0xFF556C78) : const Color(0xFF94A3B8);

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cyber indicator bar (Cyan matching mascot)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 3,
            width: widget.isActive ? 24 : 0,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: widget.isActive ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
              boxShadow: widget.isActive
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.8),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
          ),
          Icon(
            widget.isActive ? widget.activeIcon : widget.icon,
            color: widget.isActive ? widget.color : inactiveColor,
            size: 24,
            shadows: widget.isActive
                ? [
                    Shadow(
                      color: widget.color.withValues(alpha: 0.6),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          const SizedBox(height: 3),
          Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: widget.isActive ? FontWeight.w800 : FontWeight.w500,
              letterSpacing: 0.1,
              color: widget.isActive ? widget.color : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
