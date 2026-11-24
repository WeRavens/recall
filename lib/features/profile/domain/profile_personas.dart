import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';

/// Represents a preset profile character/field persona shown across
/// Profile, Dashboard, and Weekly League standings.
class ProfilePersona {
  final int index;
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;

  const ProfilePersona({
    required this.index,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,
  });

  String localizedTitle(AppLocalizations l10n) =>
      l10n.tr('ls_persona_${id}_title');

  String localizedSubtitle(AppLocalizations l10n) =>
      l10n.tr('ls_persona_${id}_sub');
}

/// Registry of built-in profession/study-field profile personas.
class ProfilePersonas {
  const ProfilePersonas._();

  static const List<ProfilePersona> all = [
    ProfilePersona(
      index: 0,
      id: 'pelajar',
      title: 'Pelajar',
      subtitle: 'Siswa aktif & pejuang nilai sekolah',
      emoji: '🎒',
      icon: Icons.school_rounded,
      primaryColor: Color(0xFF22C55E),
      secondaryColor: Color(0xFF10B981),
    ),
    ProfilePersona(
      index: 1,
      id: 'kedokteran',
      title: 'Kedokteran',
      subtitle: 'Anatomi, farmakologi & klinis medis',
      emoji: '🩺',
      icon: Icons.medical_services_rounded,
      primaryColor: Color(0xFF06B6D4),
      secondaryColor: Color(0xFF0284C7),
    ),
    ProfilePersona(
      index: 2,
      id: 'programmer',
      title: 'Programmer',
      subtitle: 'Ngoding, algoritma & rekayasa software',
      emoji: '💻',
      icon: Icons.terminal_rounded,
      primaryColor: Color(0xFF3B82F6),
      secondaryColor: Color(0xFF6366F1),
    ),
    ProfilePersona(
      index: 3,
      id: 'mahasiswa',
      title: 'Mahasiswa',
      subtitle: 'Kuliah, SKS & riset kampus',
      emoji: '🎓',
      icon: Icons.workspace_premium_rounded,
      primaryColor: Color(0xFF8B5CF6),
      secondaryColor: Color(0xFFA855F7),
    ),
    ProfilePersona(
      index: 4,
      id: 'poliglot',
      title: 'Poliglot',
      subtitle: 'JLPT, TOEFL & penguasaan bahasa asing',
      emoji: '🗣️',
      icon: Icons.translate_rounded,
      primaryColor: Color(0xFFEC4899),
      secondaryColor: Color(0xFFF43F5E),
    ),
    ProfilePersona(
      index: 5,
      id: 'ilmuwan',
      title: 'Ilmuwan',
      subtitle: 'Biologi, kimia, fisika & laboratorium',
      emoji: '🔬',
      icon: Icons.biotech_rounded,
      primaryColor: Color(0xFF14B8A6),
      secondaryColor: Color(0xFF0D9488),
    ),
    ProfilePersona(
      index: 6,
      id: 'teknik',
      title: 'Teknik',
      subtitle: 'Teknik mesin, elektro, sipil & arsitektur',
      emoji: '⚙️',
      icon: Icons.architecture_rounded,
      primaryColor: Color(0xFFF59E0B),
      secondaryColor: Color(0xFFEA580C),
    ),
    ProfilePersona(
      index: 7,
      id: 'hukum',
      title: 'Hukum',
      subtitle: 'Pasal, konstitusi & ilmu sosial',
      emoji: '⚖️',
      icon: Icons.gavel_rounded,
      primaryColor: Color(0xFFD97706),
      secondaryColor: Color(0xFFB45309),
    ),
    ProfilePersona(
      index: 8,
      id: 'ekonomi',
      title: 'Ekonomi',
      subtitle: 'Bisnis, akuntansi, manajemen & finansial',
      emoji: '📈',
      icon: Icons.trending_up_rounded,
      primaryColor: Color(0xFF0EA5E9),
      secondaryColor: Color(0xFF2563EB),
    ),
    ProfilePersona(
      index: 9,
      id: 'kreator',
      title: 'Kreator',
      subtitle: 'Seni visual, desain, musik & sastra',
      emoji: '🎨',
      icon: Icons.palette_rounded,
      primaryColor: Color(0xFFD946EF),
      secondaryColor: Color(0xFFEC4899),
    ),
    ProfilePersona(
      index: 10,
      id: 'pengajar',
      title: 'Pengajar',
      subtitle: 'Guru, dosen, tutor & pendidik',
      emoji: '📚',
      icon: Icons.menu_book_rounded,
      primaryColor: Color(0xFF10B981),
      secondaryColor: Color(0xFF059669),
    ),
    ProfilePersona(
      index: 11,
      id: 'pejuang_ujian',
      title: 'Pejuang Ujian',
      subtitle: 'UTBK, CPNS, kedinasan & sertifikasi',
      emoji: '🔥',
      icon: Icons.military_tech_rounded,
      primaryColor: Color(0xFFEF4444),
      secondaryColor: Color(0xFFF97316),
    ),
  ];

  static int get maxIndex => all.length - 1;

  static ProfilePersona byIndex(int index) => all[index.clamp(0, maxIndex)];
}

/// Circular illustrated gradient avatar with an optional bottom-right persona emoji badge.
class ProfilePersonaAvatar extends StatelessWidget {
  final int avatarIndex;
  final double radius;
  final bool showEmojiBadge;

  const ProfilePersonaAvatar({
    super.key,
    required this.avatarIndex,
    this.radius = 24,
    this.showEmojiBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final persona = ProfilePersonas.byIndex(avatarIndex);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final diameter = radius * 2;
    final badgeVisible = showEmojiBadge && radius >= 18;
    final badgeSize = (radius * 0.68).clamp(16.0, 26.0);

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [persona.primaryColor, persona.secondaryColor],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.25 : 0.75),
                width: radius >= 28 ? 2.2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: persona.primaryColor.withValues(alpha: 0.28),
                  blurRadius: radius * 0.45,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(
              persona.icon,
              size: radius * 0.96,
              color: Colors.white,
            ),
          ),
          if (badgeVisible)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF121E28) : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: persona.primaryColor.withValues(alpha: 0.7),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  persona.emoji,
                  style: TextStyle(fontSize: badgeSize * 0.56, height: 1.0),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Capsule chip highlighting a participant's chosen profession/study-field title.
class ProfilePersonaRoleChip extends StatelessWidget {
  final ProfilePersona persona;
  final bool compact;
  final AppLocalizations? l10n;
  final String? customRole;

  const ProfilePersonaRoleChip({
    super.key,
    required this.persona,
    this.compact = false,
    this.l10n,
    this.customRole,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveL10n = l10n ?? AppLocalizations.of(context);
    final roleLabel =
        (customRole != null && customRole!.trim().isNotEmpty)
            ? customRole!.trim()
            : persona.localizedTitle(effectiveL10n);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 1.5 : 3,
      ),
      decoration: BoxDecoration(
        color: persona.primaryColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: Border.all(
          color: persona.primaryColor.withValues(alpha: 0.35),
          width: 0.9,
        ),
      ),
      child: Text(
        '${persona.emoji} $roleLabel',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: compact ? 9.5 : 11,
          fontWeight: FontWeight.w800,
          color: persona.primaryColor,
        ),
      ),
    );
  }
}
