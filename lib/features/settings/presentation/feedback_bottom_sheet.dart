import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/feedback_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/tactile_button.dart';

class FeedbackBottomSheet extends ConsumerStatefulWidget {
  const FeedbackBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FeedbackBottomSheet(),
    );
  }

  @override
  ConsumerState<FeedbackBottomSheet> createState() =>
      _FeedbackBottomSheetState();
}

class _FeedbackBottomSheetState extends ConsumerState<FeedbackBottomSheet> {
  final _messageCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _category = 'bug';
  String? _imagePath;
  bool _isSending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final userEmail = ref.read(authStateProvider).asData?.value?.email ?? '';
    if (userEmail.isNotEmpty) {
      _emailCtrl.text = userEmail;
    }
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickScreenshot() async {
    HapticFeedback.selectionClick();
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
      );
      if (picked != null && mounted) {
        setState(() => _imagePath = picked.path);
      }
    } catch (_) {}
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final msg = _messageCtrl.text.trim();
    if (msg.length < 10) {
      setState(() => _errorText = l10n.tr('sp_fb_msg_short'));
      return;
    }

    setState(() {
      _isSending = true;
      _errorText = null;
    });

    final authUser = ref.read(authStateProvider).asData?.value;
    String? token;
    try {
      token = await authUser?.getIdToken();
    } catch (_) {}

    final result = await FeedbackService.submitFeedback(
      prefs: ref.read(sharedPreferencesProvider),
      category: _category,
      message: msg,
      contactEmail: _emailCtrl.text.trim(),
      imagePath: _imagePath,
      userId: authUser?.uid,
      authToken: token,
      languageCode: ref.read(appLocaleProvider).languageCode,
    );

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result.ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
            result.message,
            style: const TextStyle(
              color: Color(0xFF041E15),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } else {
      setState(() => _errorText = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final categories = <({String id, String label, IconData icon})>[
      (
        id: 'bug',
        label: l10n.tr('sp_fb_cat_bug'),
        icon: Icons.bug_report_rounded,
      ),
      (
        id: 'feature',
        label: l10n.tr('sp_fb_cat_feature'),
        icon: Icons.lightbulb_rounded,
      ),
      (
        id: 'billing',
        label: l10n.tr('sp_fb_cat_billing'),
        icon: Icons.workspace_premium_rounded,
      ),
      (
        id: 'other',
        label: l10n.tr('sp_fb_cat_other'),
        icon: Icons.chat_bubble_outline_rounded,
      ),
    ];

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 24),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.tactilePurple.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.mail_rounded,
                    color: AppColors.tactilePurple,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr('sp_fb_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF132A1E),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr('sp_fb_subtitle'),
                        style: TextStyle(
                          fontSize: 12,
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
            const SizedBox(height: 16),
            Text(
              l10n.tr('sp_fb_cat_label'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _category == cat.id;
                return ChoiceChip(
                  avatar: Icon(
                    cat.icon,
                    size: 16,
                    color: selected
                        ? AppColors.primary
                        : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary),
                  ),
                  label: Text(
                    cat.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppColors.primary.withValues(alpha: 0.16),
                  onSelected: _isSending
                      ? null
                      : (_) => setState(() => _category = cat.id),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _messageCtrl,
              enabled: !_isSending,
              minLines: 4,
              maxLines: 6,
              maxLength: 1500,
              decoration: InputDecoration(
                labelText: l10n.tr('sp_fb_msg_label'),
                hintText: l10n.tr('sp_fb_msg_hint'),
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              enabled: !_isSending,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.tr('sp_fb_email_label'),
                hintText: l10n.tr('sp_fb_email_hint'),
                prefixIcon: const Icon(Icons.alternate_email_rounded, size: 19),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_imagePath == null)
              OutlinedButton.icon(
                onPressed: _isSending ? null : _pickScreenshot,
                icon: const Icon(Icons.add_photo_alternate_rounded, size: 19),
                label: Text(l10n.tr('sp_fb_attach_btn')),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightSurfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(_imagePath!),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        File(_imagePath!).uri.pathSegments.last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isSending
                          ? null
                          : () => setState(() => _imagePath = null),
                      icon: const Icon(Icons.close_rounded, size: 17),
                      label: Text(l10n.tr('sp_fb_remove_img')),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TactileButton(
              onPressed: _isSending ? null : _submit,
              backgroundColor: AppColors.primary,
              child: Text(
                _isSending ? l10n.tr('sp_fb_sending') : l10n.tr('sp_fb_send_btn'),
                style: const TextStyle(
                  color: Color(0xFF041E15),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceElevated
                    : AppColors.lightSurfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('sp_fb_or_email'),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '${FeedbackService.developerName} • ${FeedbackService.supportEmail}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        const ClipboardData(
                          text: FeedbackService.supportEmail,
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.tr('sp_fb_email_copied'))),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(
                      l10n.tr('sp_fb_copy_email'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
