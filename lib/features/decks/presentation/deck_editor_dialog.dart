import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';

class DeckEditorDialog extends StatefulWidget {
  final DeckEntry? initialDeck;
  final String? parentId;
  final String? initialGroup;
  final List<String> availableGroups;
  final Future<void> Function({
    required String name,
    required String? groupName,
    required String? description,
    required String? coverImagePath,
    String? parentId,
  })
  onSave;

  const DeckEditorDialog({
    super.key,
    this.initialDeck,
    this.parentId,
    this.initialGroup,
    this.availableGroups = const ['Umum'],
    required this.onSave,
  });

  static Future<void> show({
    required BuildContext context,
    DeckEntry? initialDeck,
    String? parentId,
    String? initialGroup,
    List<String> availableGroups = const ['Umum'],
    required Future<void> Function({
      required String name,
      required String? groupName,
      required String? description,
      required String? coverImagePath,
      String? parentId,
    })
    onSave,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DeckEditorDialog(
        initialDeck: initialDeck,
        parentId: parentId,
        initialGroup: initialGroup,
        availableGroups: availableGroups,
        onSave: onSave,
      ),
    );
  }

  /// Shows confirmation popup asking whether to open a newly created deck right away.
  static Future<void> showOpenCreatedDeckPrompt(
    BuildContext context,
    DeckEntry deck,
  ) async {
    OsIntegrationService.instance.playSoundEffect('correct');
    if (!context.mounted) return;
    final shouldOpen = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final l10n = AppLocalizations.of(ctx);
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('dk_deck_created_title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.tr('dk_deck_created_prompt', {'name': deck.name}),
            style: TextStyle(
              fontSize: 13.5,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.tr('dk_no')),
            ),
            TactileButton.green(
              height: 40,
              isCompact: true,
              icon: Icons.open_in_new_rounded,
              text: l10n.tr('dk_open_deck_yes'),
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        );
      },
    );
    if (shouldOpen == true && context.mounted) {
      context.push('/deck/${deck.id}');
    }
  }

  @override
  State<DeckEditorDialog> createState() => _DeckEditorDialogState();
}

class _DeckEditorDialogState extends State<DeckEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _newGroupCtrl;

  late String _selectedGroup;
  bool _isCreatingNewGroup = false;
  String? _coverImagePath;
  String? _errorMessage;
  bool _isUrlInputMode = false;
  bool _isSaving = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialDeck?.name ?? '');
    _descCtrl = TextEditingController(
      text: widget.initialDeck?.description ?? '',
    );
    _coverImagePath = widget.initialDeck?.coverImagePath;
    _urlCtrl = TextEditingController();
    _newGroupCtrl = TextEditingController();

    _selectedGroup =
        widget.initialDeck?.groupName ?? widget.initialGroup ?? 'Umum';
    if (_selectedGroup.trim().isEmpty) _selectedGroup = 'Umum';

    _nameCtrl.addListener(() {
      if (_errorMessage != null) {
        setState(() => _errorMessage = null);
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _urlCtrl.dispose();
    _newGroupCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        setState(() {
          _coverImagePath = pickedFile.path;
          _isUrlInputMode = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              ).tr('dk_pick_cover_error', {'err': e}),
            ),
          ),
        );
      }
    }
  }

  void _applyUrlImage() {
    final url = _urlCtrl.text.trim();
    if (url.isNotEmpty) {
      setState(() {
        _coverImagePath = url;
        _isUrlInputMode = false;
        _urlCtrl.clear();
      });
    }
  }

  void _removeCover() {
    setState(() {
      _coverImagePath = null;
      _isUrlInputMode = false;
    });
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = l10n.tr('dk_deck_name_required'));
      return;
    }

    final isSubDeck =
        widget.parentId != null || (widget.initialDeck?.parentId != null);

    final finalGroup = _isCreatingNewGroup
        ? _newGroupCtrl.text.trim()
        : _selectedGroup.trim();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSave(
        name: name,
        groupName: isSubDeck
            ? null
            : (finalGroup.isEmpty ? 'Umum' : finalGroup),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        coverImagePath: isSubDeck ? null : _coverImagePath,
        parentId: widget.parentId,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e is ArgumentError
              ? e.message.toString()
              : l10n.tr('dk_save_deck_error', {'err': e});
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final isEditMode = widget.initialDeck != null;
    final isSubDeck =
        widget.parentId != null || (widget.initialDeck?.parentId != null);

    return Dialog(
      backgroundColor: isDark ? AppColors.tactileDarkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SizedBox(
          width: double.infinity,
          height: ResponsiveLayout.dialogHeight(
            context,
            ratio: 0.85,
            minHeight: 420.0,
            maxHeight: 680.0,
          ),
          child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.tactileBlue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isEditMode
                          ? Icons.edit_note_rounded
                          : (widget.parentId != null
                                ? Icons.folder_open_rounded
                                : Icons.style_rounded),
                      color: AppColors.tactileBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditMode
                          ? AppLocalizations.of(context).tr('dlg_edit_deck')
                          : (widget.parentId != null
                                ? AppLocalizations.of(
                                    context,
                                  ).tr('dlg_create_subdeck')
                                : AppLocalizations.of(
                                    context,
                                  ).tr('dlg_create_deck')),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const Divider(height: 20),

              // Scrollable Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Inline Error Warning Banner (Never obscured by dialog barrier)
                      if (_errorMessage != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // 1. Deck / Sub-Deck Name
                      Text(
                        isSubDeck
                            ? AppLocalizations.of(
                                context,
                              ).tr('dlg_create_subdeck')
                            : AppLocalizations.of(context).tr('dlg_deck_name'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        autofocus: !isEditMode,
                        decoration: InputDecoration(
                          hintText: isSubDeck
                              ? l10n.tr('dk_subdeck_name_hint')
                              : l10n.tr('dk_deck_name_hint'),
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColors.darkTextMuted,
                          ),
                          prefixIcon: Icon(
                            isSubDeck
                                ? Icons.folder_rounded
                                : Icons.title_rounded,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Grup / Kategori Folder (Khusus Main Deck)
                      if (!isSubDeck) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context).tr('dlg_group_cat'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.tactileYellow,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isCreatingNewGroup = !_isCreatingNewGroup;
                                  if (!_isCreatingNewGroup) {
                                    _newGroupCtrl.clear();
                                  }
                                });
                              },
                              child: Text(
                                _isCreatingNewGroup
                                    ? l10n.tr('dk_pick_from_list')
                                    : l10n.tr('dk_create_new_group_plus'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (_isCreatingNewGroup)
                          TextField(
                            controller: _newGroupCtrl,
                            autofocus: true,
                            decoration: InputDecoration(
                              hintText: l10n.tr('dk_new_group_hint'),
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: AppColors.darkTextMuted,
                              ),
                              prefixIcon: Icon(
                                Icons.create_new_folder_rounded,
                                size: 20,
                                color: AppColors.tactileYellow,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                          )
                        else
                          Builder(
                            builder: (context) {
                              final groupSet = {
                                'Umum',
                                ...widget.availableGroups,
                              };
                              if (!groupSet.contains(_selectedGroup)) {
                                groupSet.add(_selectedGroup);
                              }
                              final groupList = groupSet.toList();

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF142128)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.darkBorder
                                        : AppColors.lightBorder,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedGroup,
                                    isExpanded: true,
                                    dropdownColor: isDark
                                        ? const Color(0xFF142128)
                                        : Colors.white,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                    ),
                                    items: groupList.map((g) {
                                      return DropdownMenuItem<String>(
                                        value: g,
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.folder_rounded,
                                              size: 16,
                                              color: AppColors.tactileYellow,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              g == 'Umum'
                                                  ? l10n.tr('lib_general')
                                                  : g,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? Colors.white
                                                    : Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedGroup = val);
                                      }
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 16),
                      ],

                      // 2. Deck Description
                      Text(
                        l10n.tr('dk_desc_section'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _descCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: l10n.tr('dk_desc_hint'),
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColors.darkTextMuted,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                      if (!isSubDeck) ...[
                        const SizedBox(height: 20),

                        // 3. Cover / Wallpaper Section (Khusus Main/Root Deck)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.tr('dk_cover_section'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.accent,
                              ),
                            ),
                            if (_coverImagePath != null)
                              GestureDetector(
                                onTap: _removeCover,
                                child: Text(
                                  l10n.tr('dk_remove_cover'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _buildCoverPicker(isDark),
                        const SizedBox(height: 12),
                        _buildDefaultWallpaperOptions(isDark),
                        const SizedBox(height: 6),
                        Text(
                          widget.initialDeck == null && widget.parentId == null
                              ? l10n.tr('dk_cover_auto_hint')
                              : l10n.tr('dk_cover_edit_hint'),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Divider(height: 20),

              // Action Buttons
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TactileButton.neutral(
                      height: 42,
                      isCompact: true,
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      text: l10n.cancel,
                    ),
                    const SizedBox(width: 8),
                    TactileButton.green(
                      height: 42,
                      isCompact: true,
                      onPressed: _isSaving ? null : _handleSave,
                      icon: _isSaving ? null : Icons.check_rounded,
                      text: _isSaving
                          ? l10n.tr('dk_saving')
                          : (isEditMode
                                ? l10n.tr('dk_save_changes')
                                : (isSubDeck
                                      ? l10n.tr('dlg_create_subdeck')
                                      : l10n.createDeck)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildCoverPicker(bool isDark) {
    final l10n = AppLocalizations.of(context);
    if (_coverImagePath != null && _coverImagePath!.isNotEmpty) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Cover Image
            Image(
              image: DeckWallpapers.imageProvider(
                _coverImagePath!,
                isDark: isDark,
              ),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildErrorCoverPlaceholder(context),
            ),

            // Gradient Overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.2),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),

            // Cover badge and change actions
            Positioned(
              top: 8,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wallpaper_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.tr('dk_active_cover'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Buttons
            Positioned(
              bottom: 8,
              right: 10,
              left: 10,
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.9),
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _pickImageFromGallery,
                      icon: Icon(Icons.photo_library_outlined, size: 15),
                      label: Text(
                        l10n.tr('dk_change_from_gallery'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: AppColors.error,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _removeCover,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    tooltip: l10n.tr('dk_remove_cover'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_isUrlInputMode) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF16202E) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            TextField(
              controller: _urlCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'https://images.unsplash.com/...',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: AppColors.darkTextMuted,
                ),
                prefixIcon: const Icon(Icons.link, size: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => setState(() => _isUrlInputMode = false),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _applyUrlImage,
                  child: Text(l10n.tr('dk_apply_url')),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Default: Pick from Gallery or URL
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16202E) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF263345) : const Color(0xFFE2E8F0),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.image_outlined,
            size: 34,
            color: isDark
                ? AppColors.darkTextSecondary
                : const Color(0xFF94A3B8),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.tr('dk_cover_empty_prompt'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.darkTextSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: BorderSide(
                      color: AppColors.tactileBlue.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _pickImageFromGallery,
                  icon: Icon(
                    Icons.photo_library_outlined,
                    size: 17,
                    color: AppColors.tactileBlue,
                  ),
                  label: Text(
                    l10n.tr('dk_pick_from_gallery'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.tactileBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  side: BorderSide(
                    color: AppColors.tactilePurple.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => setState(() => _isUrlInputMode = true),
                icon: Icon(
                  Icons.link_rounded,
                  size: 17,
                  color: AppColors.tactilePurple,
                ),
                label: Text(
                  l10n.tr('dk_url_btn'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.tactilePurple,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultWallpaperOptions(bool isDark) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tr('dk_default_wallpapers'),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 62,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: DeckWallpapers.defaultsFor(isDark).length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final wallpaper = DeckWallpapers.defaultsFor(isDark)[index];
              final isSelected =
                  _coverImagePath != null &&
                  DeckWallpapers.forMode(_coverImagePath!, isDark: isDark) ==
                      wallpaper;
              return Semantics(
                button: true,
                selected: isSelected,
                label: l10n.tr('dk_default_wallpaper_item', {'n': index + 1}),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _coverImagePath = wallpaper;
                    _isUrlInputMode = false;
                  }),
                  child: Container(
                    width: 84,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(wallpaper, fit: BoxFit.cover),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildErrorCoverPlaceholder(BuildContext context) {
    return Container(
      color: Colors.black45,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_rounded,
            size: 30,
            color: Colors.white70,
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context).tr('dk_image_load_error'),
            style: const TextStyle(fontSize: 10, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
