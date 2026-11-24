import 'dart:math';
import 'package:recall/core/localization/country_flags.dart';

/// Represents a weekly bot participant's identity & persona in the League.
class LeagueBotProfile {
  final String name;
  final String countryCode;
  final String profession;
  final String bio;
  final int avatarIndex;

  const LeagueBotProfile({
    required this.name,
    required this.countryCode,
    required this.profession,
    required this.bio,
    required this.avatarIndex,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'countryCode': countryCode,
    'profession': profession,
    'bio': bio,
    'avatarIndex': avatarIndex,
  };

  factory LeagueBotProfile.fromJson(Map<String, dynamic> json) {
    final rawCode = (json['countryCode'] ?? 'ID').toString().trim().toUpperCase();
    return LeagueBotProfile(
      name: (json['name'] ?? '').toString().trim(),
      countryCode: CountryFlags.isSupported(rawCode) ? rawCode : 'ID',
      profession: (json['profession'] ?? '').toString().trim(),
      bio: (json['bio'] ?? '').toString().trim(),
      avatarIndex: ((json['avatarIndex'] as num?)?.toInt() ?? 0).clamp(0, 11),
    );
  }
}

/// Country-matched fallback bot name & avatar pool used when AI generation
/// is offline, unauthenticated, or not yet cached for the current week.
class LeagueBotFallbackPool {
  const LeagueBotFallbackPool._();

  static const Map<String, List<String>> _namesByCountry = {
    'ID': [
      'Raka Pratama',
      'Nadia Putri',
      'Dimas Wijaya',
      'Aulia Rahman',
      'Larasati Dewi',
      'Fajar Nugroho',
    ],
    'SG': [
      'Wei Ming Tan',
      'Nurul Huda',
      'Kavitha Nair',
      'Marcus Lim',
      'Chloe Goh',
    ],
    'MY': [
      'Aiman Hakim',
      'Mei Ling Tan',
      'Harith Iskandar',
      'Nur Syafiqah',
    ],
    'JP': [
      'Haruto Sato',
      'Yui Takahashi',
      'Ren Kobayashi',
      'Aoi Nakamura',
    ],
    'KR': [
      'Minjun Kim',
      'Seoyeon Park',
      'Jiwon Lee',
      'Doyoon Choi',
    ],
    'US': [
      'Liam Carter',
      'Maya Brooks',
      'Ethan Rivera',
      'Chloe Bennett',
    ],
    'GB': [
      'Oliver Bennett',
      'Amelia Clarke',
      'Harry Wilson',
      'Isla Hughes',
    ],
    'AU': [
      'Jack Taylor',
      'Sophie Mitchell',
      'Noah Campbell',
    ],
    'CA': [
      'Lucas Martin',
      'Emma Tremblay',
      'Liam Patel',
    ],
    'DE': [
      'Lukas Weber',
      'Hannah Müller',
      'Jonas Fischer',
      'Lena Becker',
    ],
    'FR': [
      'Lucas Moreau',
      'Camille Laurent',
      'Théo Bernard',
    ],
    'IT': [
      'Lorenzo Rossi',
      'Giulia Bianchi',
      'Matteo Conti',
    ],
    'NL': [
      'Daan de Vries',
      'Sanne Bakker',
      'Bram Jansen',
    ],
    'ES': [
      'Mateo García',
      'Lucía Fernández',
      'Pablo López',
    ],
    'BR': [
      'Gabriel Silva',
      'Mariana Costa',
      'Lucas Oliveira',
    ],
    'IN': [
      'Aarav Sharma',
      'Ananya Iyer',
      'Rohan Verma',
    ],
    'TH': [
      'Nattapong Chai',
      'Ploy Srisai',
      'Kittisak Wong',
    ],
    'VN': [
      'Minh Nguyen',
      'Linh Tran',
      'Anh Le',
    ],
    'PH': [
      'Rafael Santos',
      'Bea Mendoza',
      'Miguel Reyes',
    ],
    'SA': [
      'Omar Al-Qahtani',
      'Layla Al-Harbi',
      'Faisal Al-Otaibi',
    ],
    'AE': [
      'Zayed Al-Mansoori',
      'Mariam Al-Nuaimi',
    ],
    'EG': [
      'Youssef Hassan',
      'Nour El-Din',
      'Salma Ibrahim',
    ],
    'CN': [
      'Zihan Wang',
      'Yutong Chen',
      'Haoran Zhang',
    ],
    'TR': [
      'Emre Yılmaz',
      'Zeynep Kaya',
      'Kerem Demir',
    ],
  };

  /// Generates a deterministic list of [count] fallback bots whose names
  /// always match their assigned [countryCode].
  static List<LeagueBotProfile> generate({
    required int count,
    required Random rng,
  }) {
    final countries = List<CountryFlag>.from(CountryFlags.all)..shuffle(rng);
    final usedNames = <String>{};
    final result = <LeagueBotProfile>[];

    for (var i = 0; i < count; i++) {
      final country = countries[i % countries.length];
      final pool = _namesByCountry[country.code] ?? const ['Alex Rivera'];
      final startIdx = rng.nextInt(pool.length);
      var pickedName = pool[startIdx];
      for (var offset = 0; offset < pool.length; offset++) {
        final candidate = pool[(startIdx + offset) % pool.length];
        if (!usedNames.contains(candidate)) {
          pickedName = candidate;
          break;
        }
      }
      usedNames.add(pickedName);

      final avatarIdx = rng.nextInt(12);
      result.add(
        LeagueBotProfile(
          name: pickedName,
          countryCode: country.code,
          profession: '',
          bio: '',
          avatarIndex: avatarIdx,
        ),
      );
    }

    return result;
  }
}
