import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/markdown_card_view.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/image_occlusion_editor_dialog.dart';

enum CardMediaType { image, audio }

class CardMediaAttachment {
  final CardMediaType type;
  final String pathOrUrl;
  final String label;
  final List<OcclusionRect> occlusionRects;

  const CardMediaAttachment({
    required this.type,
    required this.pathOrUrl,
    this.label = '',
    this.occlusionRects = const [],
  });

  CardMediaAttachment copyWith({
    CardMediaType? type,
    String? pathOrUrl,
    String? label,
    List<OcclusionRect>? occlusionRects,
  }) {
    return CardMediaAttachment(
      type: type ?? this.type,
      pathOrUrl: pathOrUrl ?? this.pathOrUrl,
      label: label ?? this.label,
      occlusionRects: occlusionRects ?? this.occlusionRects,
    );
  }

  String toMarkdown() {
    if (type == CardMediaType.audio) {
      final cleanLabel = label.replaceAll(']', '').trim();
      final fallback = p.basename(pathOrUrl).replaceAll(']', '').trim();
      final effectiveLabel = cleanLabel.isNotEmpty
          ? cleanLabel
          : (fallback.isNotEmpty ? fallback : 'Audio');
      return '![audio:$effectiveLabel]($pathOrUrl)';
    }
    final imgAlt = OcclusionRect.formatAlt(occlusionRects);
    return '![$imgAlt]($pathOrUrl)';
  }
}

class CardEditorDialog extends StatefulWidget {
  final String? deckId;
  final List<dynamic>? deckList;
  final FlashcardWithTags? initialCard;
  final String? initialQuestion;
  final List<CardMediaAttachment>? initialFrontMedia;
  final List<CardMediaAttachment>? initialBackMedia;
  final Future<void> Function({
    required String deckId,
    required String front,
    required String back,
    required List<String> tags,
  }) onSave;

  const CardEditorDialog({
    super.key,
    this.deckId,
    this.deckList,
    this.initialCard,
    this.initialQuestion,
    this.initialFrontMedia,
    this.initialBackMedia,
    required this.onSave,
  });

  static Future<void> show({
    required BuildContext context,
    String? deckId,
    List<dynamic>? deckList,
    FlashcardWithTags? initialCard,
    String? initialQuestion,
    List<CardMediaAttachment>? initialFrontMedia,
    List<CardMediaAttachment>? initialBackMedia,
    required Future<void> Function({
      required String deckId,
      required String front,
      required String back,
      required List<String> tags,
    }) onSave,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CardEditorDialog(
        deckId: deckId,
        deckList: deckList,
        initialCard: initialCard,
        initialQuestion: initialQuestion,
        initialFrontMedia: initialFrontMedia,
        initialBackMedia: initialBackMedia,
        onSave: onSave,
      ),
    );
  }

  @override
  State<CardEditorDialog> createState() => _CardEditorDialogState();
}

class _CardEditorDialogState extends State<CardEditorDialog> {
  late final TextEditingController _questionCtrl;
  late final TextEditingController _answerCtrl;
  late final TextEditingController _hintCtrl;
  late final TextEditingController _tagsCtrl;
  late final TextEditingController _frontUrlCtrl;
  late final TextEditingController _backUrlCtrl;

  String? _selectedDeckId;
  final List<CardMediaAttachment> _frontMedia = [];
  final List<CardMediaAttachment> _backMedia = [];
  String? _errorMessage;
  bool _isFrontUrlInputMode = false;
  bool _isBackUrlInputMode = false;
  bool _isSaving = false;
  bool _createReverseCard = false;

  final ImagePicker _picker = ImagePicker();

  ({String cleanedText, List<CardMediaAttachment> media})
      _extractMediaAndCleanText(String raw) {
    final parsed = <CardMediaAttachment>[];
    final combinedRegex = RegExp(r'!\[(.*?)\]\((.*?)\)|\[sound:([^\]]+)\]');

    for (final match in combinedRegex.allMatches(raw)) {
      final soundSrc = match.group(3)?.trim();
      if (soundSrc != null && soundSrc.isNotEmpty) {
        parsed.add(
          CardMediaAttachment(
            type: CardMediaType.audio,
            pathOrUrl: soundSrc,
            label: p.basename(soundSrc),
          ),
        );
        continue;
      }

      final alt = (match.group(1) ?? '').trim();
      final uri = (match.group(2) ?? '').trim();
      if (uri.isEmpty) continue;

      final altLower = alt.toLowerCase();
      if (altLower.startsWith('audio') || MarkdownCardView.isAudioPath(uri)) {
        final label = altLower.startsWith('audio:')
            ? alt.substring(6).trim()
            : (altLower == 'audio' ? p.basename(uri) : alt);
        parsed.add(
          CardMediaAttachment(
            type: CardMediaType.audio,
            pathOrUrl: uri,
            label: label.isNotEmpty ? label : p.basename(uri),
          ),
        );
      } else {
        parsed.add(
          CardMediaAttachment(
            type: CardMediaType.image,
            pathOrUrl: uri,
            label: p.basename(uri),
            occlusionRects: OcclusionRect.parseAlt(alt),
          ),
        );
      }
    }

    final cleaned = raw.replaceAll(combinedRegex, '').trim();
    return (cleanedText: cleaned, media: parsed);
  }

  @override
  void initState() {
    super.initState();

    _selectedDeckId = widget.deckId ??
        (widget.deckList != null && widget.deckList!.isNotEmpty
            ? widget.deckList!.first.deck.id
            : null);

    if (widget.initialFrontMedia != null) {
      _frontMedia.addAll(widget.initialFrontMedia!);
    }
    if (widget.initialBackMedia != null) {
      _backMedia.addAll(widget.initialBackMedia!);
    }

    String initialQuestion = widget.initialQuestion ?? '';
    String initialAnswer = '';
    String initialHint = '';
    String initialTags = '';

    if (widget.initialCard != null) {
      final card = widget.initialCard!.card;
      initialTags = widget.initialCard!.tags.map((t) => t.name).join(', ');

      // Parse Hint from front
      String rawFront = card.front;
      if (rawFront.contains('--hint--')) {
        final parts = rawFront.split('--hint--');
        rawFront = parts[0];
        initialHint = parts.length > 1 ? parts[1].trim() : '';
      }

      final frontParsed = _extractMediaAndCleanText(rawFront);
      final backParsed = _extractMediaAndCleanText(card.back);

      _frontMedia
        ..clear()
        ..addAll(frontParsed.media);

      // Avoid duplicating auto-copied occlusion answer images when re-editing.
      final occludedFrontImages = _frontMedia
          .where(
            (m) => m.type == CardMediaType.image && m.occlusionRects.isNotEmpty,
          )
          .toList();

      _backMedia.clear();
      for (final item in backParsed.media) {
        final isOccludedMirror =
            item.type == CardMediaType.image &&
            item.occlusionRects.isNotEmpty &&
            occludedFrontImages.any(
              (f) =>
                  f.pathOrUrl == item.pathOrUrl &&
                  OcclusionRect.formatAlt(f.occlusionRects) ==
                      OcclusionRect.formatAlt(item.occlusionRects),
            );
        if (!isOccludedMirror) {
          _backMedia.add(item);
        }
      }

      initialQuestion = frontParsed.cleanedText;
      initialAnswer = backParsed.cleanedText;
    }

    _questionCtrl = TextEditingController(text: initialQuestion);
    _answerCtrl = TextEditingController(text: initialAnswer);
    _hintCtrl = TextEditingController(text: initialHint);
    _tagsCtrl = TextEditingController(text: initialTags);
    _frontUrlCtrl = TextEditingController();
    _backUrlCtrl = TextEditingController();

    _questionCtrl.addListener(() {
      if (_errorMessage != null) setState(() => _errorMessage = null);
    });
    _answerCtrl.addListener(() {
      if (_errorMessage != null) setState(() => _errorMessage = null);
    });
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    _answerCtrl.dispose();
    _hintCtrl.dispose();
    _tagsCtrl.dispose();
    _frontUrlCtrl.dispose();
    _backUrlCtrl.dispose();
    super.dispose();
  }

  List<CardMediaAttachment> _mediaListForSide(bool isFront) =>
      isFront ? _frontMedia : _backMedia;

  Future<String> _copyToCardMediaDir(
    String sourcePath, {
    required String defaultExt,
    required int sequenceIndex,
  }) async {
    var resolvedPath = sourcePath;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(p.join(docsDir.path, 'card_images'));
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }
      final ext = p.extension(sourcePath).isNotEmpty
          ? p.extension(sourcePath)
          : defaultExt;
      final savedPath = p.join(
        imagesDir.path,
        'card_${DateTime.now().microsecondsSinceEpoch}_$sequenceIndex$ext',
      );
      await File(sourcePath).copy(savedPath);
      resolvedPath = savedPath;
    } catch (_) {
      // Fallback to original path in unit test or restricted environments
    }
    return resolvedPath;
  }

  Future<void> _pickImagesForSide(bool isFront) async {
    try {
      List<XFile> pickedFiles = [];
      try {
        pickedFiles = await _picker.pickMultiImage(
          maxWidth: 1200,
          maxHeight: 1200,
          imageQuality: 85,
        );
      } catch (_) {
        final single = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1200,
          maxHeight: 1200,
          imageQuality: 85,
        );
        if (single != null) pickedFiles = [single];
      }

      if (pickedFiles.isEmpty) return;

      final added = <CardMediaAttachment>[];
      for (var i = 0; i < pickedFiles.length; i++) {
        final picked = pickedFiles[i];
        final resolvedPath = await _copyToCardMediaDir(
          picked.path,
          defaultExt: '.jpg',
          sequenceIndex: i,
        );
        added.add(
          CardMediaAttachment(
            type: CardMediaType.image,
            pathOrUrl: resolvedPath,
            label: p.basename(picked.path),
          ),
        );
      }

      if (mounted) {
        setState(() {
          _mediaListForSide(isFront).addAll(added);
          if (isFront) {
            _isFrontUrlInputMode = false;
          } else {
            _isBackUrlInputMode = false;
          }
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).tr('st_ce_pick_img_err', {'err': e}),
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickAudioForSide(bool isFront) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'mp3',
          'wav',
          'm4a',
          'aac',
          'ogg',
          'flac',
          'opus',
        ],
        allowMultiple: true,
      );
      if (result == null || result.files.isEmpty) return;

      final added = <CardMediaAttachment>[];
      for (var i = 0; i < result.files.length; i++) {
        final picked = result.files[i];
        final rawPath = picked.path;
        if (rawPath == null || rawPath.isEmpty) continue;
        final resolvedPath = await _copyToCardMediaDir(
          rawPath,
          defaultExt: '.mp3',
          sequenceIndex: i,
        );
        added.add(
          CardMediaAttachment(
            type: CardMediaType.audio,
            pathOrUrl: resolvedPath,
            label: picked.name.trim().isNotEmpty
                ? picked.name.trim()
                : p.basename(rawPath),
          ),
        );
      }

      if (added.isNotEmpty && mounted) {
        setState(() {
          _mediaListForSide(isFront).addAll(added);
          if (isFront) {
            _isFrontUrlInputMode = false;
          } else {
            _isBackUrlInputMode = false;
          }
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              ).tr('st_ce_pick_audio_err', {'err': e}),
            ),
          ),
        );
      }
    }
  }

  void _applyUrlMedia(bool isFront) {
    final ctrl = isFront ? _frontUrlCtrl : _backUrlCtrl;
    final url = ctrl.text.trim();
    if (url.isEmpty) return;
    final isAudio = MarkdownCardView.isAudioPath(url);
    final baseName = p.basename(url.split('?').first.split('#').first);
    setState(() {
      _mediaListForSide(isFront).add(
        CardMediaAttachment(
          type: isAudio ? CardMediaType.audio : CardMediaType.image,
          pathOrUrl: url,
          label: baseName,
        ),
      );
      if (isFront) {
        _isFrontUrlInputMode = false;
      } else {
        _isBackUrlInputMode = false;
      }
      ctrl.clear();
      _errorMessage = null;
    });
  }

  void _removeMediaAt(bool isFront, int index) {
    setState(() {
      final list = _mediaListForSide(isFront);
      if (index >= 0 && index < list.length) {
        list.removeAt(index);
      }
    });
  }

  Future<void> _openOcclusionEditor(bool isFront, int index) async {
    final list = _mediaListForSide(isFront);
    if (index < 0 || index >= list.length) return;
    final item = list[index];
    if (item.type != CardMediaType.image || item.pathOrUrl.isEmpty) return;

    final updated = await ImageOcclusionEditorDialog.show(
      context,
      imagePath: item.pathOrUrl,
      initialRects: item.occlusionRects,
    );
    if (updated != null && mounted) {
      setState(() {
        list[index] = item.copyWith(occlusionRects: updated);
        _errorMessage = null;
      });
    }
  }

  void _insertClozeDeletion() {
    final text = _questionCtrl.text;
    final selection = _questionCtrl.selection;
    if (selection.isValid && !selection.isCollapsed && selection.end <= text.length) {
      final selectedText = text.substring(selection.start, selection.end);
      final updated = text.replaceRange(selection.start, selection.end, '{{$selectedText}}');
      _questionCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(
          offset: selection.start + selectedText.length + 4,
        ),
      );
      if (_answerCtrl.text.trim().isEmpty) {
        _answerCtrl.text = selectedText.trim();
      }
    } else {
      final prefix = text.isEmpty || text.endsWith(' ') ? '' : ' ';
      final placeholder = AppLocalizations.of(
        context,
      ).tr('st_ce_cloze_placeholder');
      final updated = '$text$prefix{{$placeholder}}';
      _questionCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection(
          baseOffset: updated.length - placeholder.length - 2,
          extentOffset: updated.length - 2,
        ),
      );
    }
    HapticFeedback.selectionClick();
  }

  void _insertMathFormula() {
    final text = _questionCtrl.text;
    final selection = _questionCtrl.selection;
    if (selection.isValid && selection.start != selection.end) {
      final selectedText = text.substring(selection.start, selection.end);
      final wrapped = '\$$selectedText\$';
      final updated = text.replaceRange(selection.start, selection.end, wrapped);
      _questionCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(
          offset: selection.start + wrapped.length,
        ),
      );
    } else {
      final prefix = text.isEmpty || text.endsWith(' ') ? '' : ' ';
      const template = r'$$\frac{a}{b}$$';
      final updated = '$text$prefix$template';
      _questionCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection(
          baseOffset: updated.length - 8,
          extentOffset: updated.length - 7,
        ),
      );
    }
    HapticFeedback.selectionClick();
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    final question = _questionCtrl.text.trim();
    final answer = _answerCtrl.text.trim();
    final hint = _hintCtrl.text.trim();
    final targetDeckId = _selectedDeckId ?? widget.deckId;

    if (targetDeckId == null || targetDeckId.isEmpty) {
      setState(() => _errorMessage = l10n.tr('st_ce_err_deck'));
      return;
    }

    if (question.isEmpty && _frontMedia.isEmpty) {
      setState(() => _errorMessage = l10n.tr('st_ce_err_front'));
      return;
    }

    final occludedFrontImages = _frontMedia
        .where(
          (m) => m.type == CardMediaType.image && m.occlusionRects.isNotEmpty,
        )
        .toList();

    if (answer.isEmpty && _backMedia.isEmpty && occludedFrontImages.isEmpty) {
      setState(() => _errorMessage = l10n.tr('st_ce_err_back'));
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final frontParts = <String>[
        for (final m in _frontMedia) m.toMarkdown(),
        if (question.isNotEmpty) question,
      ];
      String finalFront = frontParts.join('\n\n');

      final backParts = <String>[
        for (final occ in occludedFrontImages)
          if (!_backMedia.any(
            (b) =>
                b.type == CardMediaType.image &&
                b.pathOrUrl == occ.pathOrUrl &&
                OcclusionRect.formatAlt(b.occlusionRects) ==
                    OcclusionRect.formatAlt(occ.occlusionRects),
          ))
            occ.toMarkdown(),
        for (final m in _backMedia) m.toMarkdown(),
        if (answer.isNotEmpty) answer,
      ];
      final String finalBack = backParts.join('\n\n');

      // Append hint if provided
      if (hint.isNotEmpty) {
        finalFront = '$finalFront\n--hint--\n$hint';
      }

      final tags = _tagsCtrl.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      await widget.onSave(
        deckId: targetDeckId,
        front: finalFront,
        back: finalBack,
        tags: tags,
      );

      // Create Reverse Card (2-way study) if enabled and creating a new card
      if (_createReverseCard && widget.initialCard == null) {
        final reverseFront = [
          for (final m in _backMedia) m.toMarkdown(),
          if (answer.isNotEmpty) answer,
        ].join('\n\n');
        final reverseBack = [
          for (final m in _frontMedia)
            m.copyWith(occlusionRects: const []).toMarkdown(),
          if (question.isNotEmpty) question,
        ].join('\n\n');

        if (reverseFront.isNotEmpty && reverseBack.isNotEmpty) {
          await widget.onSave(
            deckId: targetDeckId,
            front: reverseFront,
            back: reverseBack,
            tags: [...tags, 'reverse'],
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e is ArgumentError
              ? e.message.toString()
              : l10n.tr('st_ce_err_save', {'err': e});
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.initialCard != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dialogHeight = ResponsiveLayout.dialogHeight(
      context,
      ratio: 0.82,
      minHeight: 450.0,
      maxHeight: 680.0,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SizedBox(
          height: dialogHeight,
          width: double.infinity,
          child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Icon(
                    isEdit ? Icons.edit_note_rounded : Icons.post_add_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEdit
                          ? AppLocalizations.of(context).tr('dlg_edit_card')
                          : AppLocalizations.of(context).tr('dlg_create_card'),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 16),

              // Form Body
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Inline Error Warning Banner (Never obscured by dialog barrier)
                      if (_errorMessage != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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

                      // Deck Selector (if deckList is available and creating new card)
                      if (!isEdit && widget.deckList != null && widget.deckList!.isNotEmpty) ...[
                        Text(
                          l10n.tr('st_ce_select_deck'),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedDeckId,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: widget.deckList!.map<DropdownMenuItem<String>>((item) {
                            return DropdownMenuItem<String>(
                              value: item.deck.id,
                              child: Text(item.deck.name, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedDeckId = val);
                          },
                        ),
                        SizedBox(height: 16),
                      ],

                      // 1. Sisi Depan (Front) Field + Multi-Media
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.tr('st_ce_front_side'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Tooltip(
                                    message: l10n.tr('st_ce_latex_tooltip'),
                                    child: InkWell(
                                      onTap: _insertMathFormula,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.accent.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.accent.withValues(
                                              alpha: 0.4,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          l10n.tr('st_ce_add_formula'),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Tooltip(
                                    message: l10n.tr('st_ce_cloze_tooltip'),
                                    child: InkWell(
                                      onTap: _insertClozeDeletion,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AppColors.primary.withValues(
                                              alpha: 0.4,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          l10n.tr('st_ce_add_cloze'),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _questionCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: l10n.tr('st_ce_front_hint'),
                          hintStyle: TextStyle(fontSize: 13, color: AppColors.darkTextMuted),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildSideMediaSection(isFront: true, isDark: isDark),
                      const SizedBox(height: 16),

                      // 2. Dedicated Hint / Petunjuk Field
                      Text(
                        l10n.tr('dlg_hint_label'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _hintCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: l10n.tr('st_ce_hint_hint'),
                          hintStyle: TextStyle(fontSize: 13, color: AppColors.darkTextMuted),
                          prefixIcon: const Icon(Icons.lightbulb_outline, size: 20, color: AppColors.warning),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Sisi Belakang (Back) Field + Multi-Media
                      Text(
                        l10n.tr('dlg_back_label'),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accent),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _answerCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: l10n.tr('st_ce_back_hint'),
                          hintStyle: TextStyle(fontSize: 13, color: AppColors.darkTextMuted),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildSideMediaSection(isFront: false, isDark: isDark),
                      const SizedBox(height: 16),

                      // 4. Dedicated Tag Field
                      Text(
                        l10n.tr('dlg_tags_label'),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkTextSecondary),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _tagsCtrl,
                        decoration: InputDecoration(
                          hintText: l10n.tr('st_ce_tags_hint'),
                          hintStyle: TextStyle(fontSize: 13, color: AppColors.darkTextMuted),
                          prefixIcon: Icon(Icons.tag, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),

                      // 5. Reverse Card (2-Way Study) Toggle
                      if (!isEdit) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _createReverseCard
                                  ? AppColors.accent
                                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              width: _createReverseCard ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.sync_alt_rounded,
                                color: _createReverseCard ? AppColors.accent : Colors.grey,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.tr('st_ce_reverse_title'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      l10n.tr('st_ce_reverse_sub'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _createReverseCard,
                                activeThumbColor: AppColors.accent,
                                onChanged: (val) {
                                  setState(() => _createReverseCard = val);
                                  HapticFeedback.selectionClick();
                                },
                              ),
                            ],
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
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      text: l10n.cancel,
                    ),
                    const SizedBox(width: 8),
                    TactileButton.green(
                      height: 42,
                      isCompact: true,
                      onPressed: _isSaving ? null : _handleSave,
                      icon: _isSaving ? null : Icons.check_rounded,
                      text: _isSaving
                          ? l10n.tr('st_ce_saving')
                          : l10n.tr('st_ce_save_btn'),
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

  Widget _buildSideMediaSection({
    required bool isFront,
    required bool isDark,
  }) {
    final l10n = AppLocalizations.of(context);
    final mediaList = _mediaListForSide(isFront);
    final isUrlMode = isFront ? _isFrontUrlInputMode : _isBackUrlInputMode;
    final urlCtrl = isFront ? _frontUrlCtrl : _backUrlCtrl;
    final accentColor = isFront ? AppColors.primary : AppColors.accent;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C27) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: mediaList.isNotEmpty
              ? accentColor.withValues(alpha: 0.4)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.perm_media_outlined, size: 14, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  mediaList.isEmpty
                      ? l10n.tr(
                          isFront
                              ? 'st_ce_media_front_opt'
                              : 'st_ce_media_back_opt',
                        )
                      : l10n.tr(
                          isFront
                              ? 'st_ce_media_front_count'
                              : 'st_ce_media_back_count',
                          {'n': mediaList.length},
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          if (mediaList.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (var i = 0; i < mediaList.length; i++)
              _buildMediaAttachmentTile(
                isFront: isFront,
                index: i,
                item: mediaList[i],
                isDark: isDark,
              ),
          ],
          if (isUrlMode) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF16202E) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: urlCtrl,
                      decoration: InputDecoration(
                        hintText: l10n.tr('st_ce_url_hint'),
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: AppColors.darkTextMuted,
                        ),
                        isDense: true,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _applyUrlMedia(isFront),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    child: Text(
                      l10n.tr('st_ce_apply'),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() {
                      if (isFront) {
                        _isFrontUrlInputMode = false;
                      } else {
                        _isBackUrlInputMode = false;
                      }
                    }),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickImagesForSide(isFront),
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
                label: Text(
                  l10n.tr('st_ce_add_image'),
                  style: const TextStyle(fontSize: 11.5),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickAudioForSide(isFront),
                icon: const Icon(Icons.audiotrack_outlined, size: 16),
                label: Text(
                  l10n.tr('st_ce_add_audio'),
                  style: const TextStyle(fontSize: 11.5),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  if (isFront) {
                    _isFrontUrlInputMode = !_isFrontUrlInputMode;
                  } else {
                    _isBackUrlInputMode = !_isBackUrlInputMode;
                  }
                }),
                icon: const Icon(Icons.link, size: 16),
                label: Text(
                  l10n.tr('st_ce_add_url'),
                  style: const TextStyle(fontSize: 11.5),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaAttachmentTile({
    required bool isFront,
    required int index,
    required CardMediaAttachment item,
    required bool isDark,
  }) {
    final l10n = AppLocalizations.of(context);
    if (item.type == CardMediaType.audio) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: AudioAttachmentPlayer(
                source: item.pathOrUrl,
                label: item.label,
                compact: true,
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              icon: Icon(Icons.delete_outline, color: AppColors.error, size: 20),
              tooltip: l10n.tr('st_ce_del_audio'),
              onPressed: () => _removeMediaAt(isFront, index),
            ),
          ],
        ),
      );
    }

    final isNetwork = item.pathOrUrl.startsWith('http://') ||
        item.pathOrUrl.startsWith('https://');
    final displayName = item.label.trim().isNotEmpty
        ? item.label.trim()
        : p.basename(item.pathOrUrl);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF16202E) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 56,
              height: 56,
              color: Colors.black26,
              child: isNetwork
                  ? Image.network(
                      item.pathOrUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 24),
                    )
                  : Image.file(
                      File(item.pathOrUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.image, size: 24),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => _openOcclusionEditor(isFront, index),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: item.occlusionRects.isNotEmpty
                          ? AppColors.primary.withValues(alpha: 0.16)
                          : AppColors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: item.occlusionRects.isNotEmpty
                            ? AppColors.primary
                            : AppColors.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.crop_free_rounded,
                          size: 13,
                          color: item.occlusionRects.isNotEmpty
                              ? AppColors.primary
                              : AppColors.accent,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            item.occlusionRects.isEmpty
                                ? l10n.tr('st_ce_occlusion_add')
                                : l10n.tr('st_ce_occlusion_count', {
                                    'n': item.occlusionRects.length,
                                  }),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: item.occlusionRects.isNotEmpty
                                  ? AppColors.primary
                                  : AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppColors.error, size: 20),
            tooltip: l10n.tr('st_ce_del_image'),
            onPressed: () => _removeMediaAt(isFront, index),
          ),
        ],
      ),
    );
  }
}
