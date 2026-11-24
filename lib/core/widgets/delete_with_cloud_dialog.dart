import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/cloud_sync_service.dart';
import 'package:recall/core/theme/app_colors.dart';

class DeleteConfirmationResult {
  final bool deleteFromCloud;

  const DeleteConfirmationResult({required this.deleteFromCloud});
}

/// Shows a delete confirmation dialog and, when a signed-in Pro user is online,
/// presents an option to also delete the matching item(s) from Cloud backup.
Future<DeleteConfirmationResult?> showDeleteConfirmationWithCloudOption({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required String body,
}) async {
  final isPro = ref.read(isPremiumProvider);
  final user = ref.read(authStateProvider).asData?.value;
  final canOfferCloudDelete =
      isPro && user != null && await CloudSyncService.hasInternetConnection();
  if (!context.mounted) return null;

  var alsoDeleteCloud = false;
  return showDialog<DeleteConfirmationResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        final l10n = AppLocalizations.of(dialogCtx);
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(body),
              if (canOfferCloudDelete) ...[
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setDialogState(
                    () => alsoDeleteCloud = !alsoDeleteCloud,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.tactileOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.tactileOrange.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: alsoDeleteCloud,
                            activeColor: AppColors.error,
                            onChanged: (val) => setDialogState(
                              () => alsoDeleteCloud = val ?? false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('del_also_cloud_label'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.tr('del_also_cloud_sub'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: Theme.of(dialogCtx).brightness ==
                                          Brightness.dark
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
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(
                ctx,
                DeleteConfirmationResult(deleteFromCloud: alsoDeleteCloud),
              ),
              child: Text(l10n.tr('common_delete')),
            ),
          ],
        );
      },
    ),
  );
}

/// Records tombstones and immediately removes deleted decks/cards from Cloud
/// when the user opted to delete from Cloud as well. Returns a localized feedback message.
Future<String?> propagateCloudDeletion({
  required WidgetRef ref,
  required bool deleteFromCloud,
  Set<String> deckIds = const {},
  Set<String> cardIds = const {},
}) async {
  if (!deleteFromCloud) return null;
  final settingsRepo = ref.read(settingsRepositoryProvider);
  final l10n = AppLocalizations.forCode(ref.read(appLocaleProvider).languageCode);
  await settingsRepo.recordDeletedDecks(deckIds);
  await settingsRepo.recordDeletedFlashcards(cardIds);

  final user = ref.read(authStateProvider).asData?.value;
  final isPro = ref.read(isPremiumProvider);
  if (user == null || !isPro) return null;

  try {
    final cloudSync = ref.read(cloudSyncServiceProvider);
    final lang = ref.read(appLocaleProvider).languageCode;
    if (deckIds.isNotEmpty) {
      await cloudSync.deleteDecksFromCloud(
        userId: user.uid,
        deckIds: deckIds,
        languageCode: lang,
      );
    } else if (cardIds.isNotEmpty) {
      await cloudSync.deleteFlashcardsFromCloud(
        userId: user.uid,
        cardIds: cardIds,
        languageCode: lang,
      );
    }
    return l10n.tr('del_cloud_done');
  } catch (_) {
    // Tombstones remain saved locally so the deletion applies on next sync.
    return l10n.tr('del_cloud_queued');
  }
}
