import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';

class StarterDeckService {
  /// Creates a localized 5-card starter deck (or reuses it if already created)
  /// so first-time users can immediately experience study mode and meet the
  /// 5-card League minimum.
  static Future<DeckEntry> ensureStarterDeck({
    required DecksRepository decksRepo,
    required FlashcardsRepository cardsRepo,
    required AppLocalizations l10n,
  }) async {
    final deckName = l10n.tr('it_sd_name');
    final existing = await decksRepo.findActiveRootDeckByName(deckName);
    if (existing != null && existing.totalCards > 0) {
      return existing.deck;
    }

    final deck = await decksRepo.createDeck(
      deckName,
      groupName: 'Umum',
      description: l10n.tr('it_sd_desc'),
    );

    final cards = <({String q, String a})>[
      (q: l10n.tr('it_sd_q1'), a: l10n.tr('it_sd_a1')),
      (q: l10n.tr('it_sd_q2'), a: l10n.tr('it_sd_a2')),
      (q: l10n.tr('it_sd_q3'), a: l10n.tr('it_sd_a3')),
      (q: l10n.tr('it_sd_q4'), a: l10n.tr('it_sd_a4')),
      (q: l10n.tr('it_sd_q5'), a: l10n.tr('it_sd_a5')),
    ];

    for (final item in cards) {
      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: item.q,
        back: item.a,
        tagNames: const ['starter-guide'],
      );
    }

    return deck;
  }
}
