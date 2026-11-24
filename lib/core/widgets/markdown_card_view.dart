import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:path/path.dart' as p;
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/latex_formula_widget.dart';
import 'package:recall/features/flashcards/presentation/image_occlusion_editor_dialog.dart';
import 'package:video_player/video_player.dart';

class MarkdownCardView extends StatefulWidget {
  final String content;
  final bool isAnswer;
  final bool isRevealed;
  final TextStyle? baseStyle;

  const MarkdownCardView({
    super.key,
    required this.content,
    this.isAnswer = false,
    this.isRevealed = false,
    this.baseStyle,
  });

  static const _audioExtensions = <String>{
    '.mp3',
    '.wav',
    '.m4a',
    '.aac',
    '.ogg',
    '.flac',
    '.opus',
  };

  /// Returns true if [pathOrUrl] ends with a recognized audio file extension.
  static bool isAudioPath(String pathOrUrl) {
    final clean = pathOrUrl.trim().split('?').first.split('#').first.toLowerCase();
    return _audioExtensions.any(clean.endsWith);
  }

  /// Extracts readable plain-text preview or a clear media label for media-only cards.
  static String plainTextPreview(
    String raw, {
    String emptyFallback = '🖼️ [Media]',
    AppLocalizations? l10n,
  }) {
    var text = raw;
    if (text.contains('\n--hint--\n')) {
      text = text.split('\n--hint--\n').first;
    } else if (text.contains('--hint--')) {
      text = text.split('--hint--').first;
    }

    var hasImage = false;
    var hasAudio = false;

    final mdRegex = RegExp(r'!\[(.*?)\]\((.*?)\)');
    for (final match in mdRegex.allMatches(text)) {
      final alt = (match.group(1) ?? '').trim().toLowerCase();
      final uri = (match.group(2) ?? '').trim();
      if (alt.startsWith('audio') || isAudioPath(uri)) {
        hasAudio = true;
      } else if (uri.isNotEmpty) {
        hasImage = true;
      }
    }

    final soundRegex = RegExp(r'\[sound:([^\]]+)\]');
    if (soundRegex.hasMatch(text)) {
      hasAudio = true;
    }

    text = text
        .replaceAll(mdRegex, '')
        .replaceAll(soundRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isNotEmpty) return text;
    final tr = l10n ?? AppLocalizations.forCode('id');
    if (hasImage && hasAudio) return tr.tr('st_md_media_img_audio');
    if (hasAudio) return tr.tr('st_md_media_audio');
    if (hasImage) return tr.tr('st_md_media_img');
    return emptyFallback;
  }

  @override
  State<MarkdownCardView> createState() => _MarkdownCardViewState();
}

class _MarkdownCardViewState extends State<MarkdownCardView> {
  final Set<int> _revealedClozes = {};
  final Set<int> _revealedOcclusions = {};

  @override
  void didUpdateWidget(covariant MarkdownCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRevealed != oldWidget.isRevealed) {
      if (!widget.isRevealed) {
        _revealedClozes.clear();
        _revealedOcclusions.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check for hint delimiter
    String mainText = widget.content;
    String? hintText;
    if (mainText.contains('\n--hint--\n')) {
      final parts = mainText.split('\n--hint--\n');
      mainText = parts[0];
      hintText = parts.length > 1 ? parts[1] : null;
    } else if (mainText.contains('--hint--')) {
      final parts = mainText.split('--hint--');
      mainText = parts[0];
      hintText = parts.length > 1 ? parts[1] : null;
    }

    // Normalize legacy Anki [sound:...] markers to audio markdown tags.
    mainText = mainText.replaceAllMapped(RegExp(r'\[sound:([^\]]+)\]'), (m) {
      final src = (m.group(1) ?? '').trim();
      if (src.isEmpty) return '';
      final base = p.basename(src).replaceAll(']', '').trim();
      final label = base.isNotEmpty ? base : 'Audio';
      return '![audio:$label]($src)';
    });

    // Process Cloze Deletions: {{c1::answer}} or {{answer}}
    final hasCloze = RegExp(r'\{\{(?:c\d+::)?(.+?)\}\}').hasMatch(mainText);

    Widget contentWidget;
    if (hasCloze) {
      final mediaRegex = RegExp(r'!\[[^\]]*\]\([^)]+\)');
      final mediaMatches = mediaRegex.allMatches(mainText).toList();
      if (mediaMatches.isNotEmpty) {
        final mediaMarkdown = mediaMatches.map((m) => m.group(0)!).join('\n\n');
        final textOnly = mainText.replaceAll(mediaRegex, '').trim();
        contentWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMarkdownBody(mediaMarkdown, isDark),
            if (textOnly.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildClozeContent(textOnly, isDark),
            ],
          ],
        );
      } else {
        contentWidget = _buildClozeContent(mainText, isDark);
      }
    } else if (!mainText.contains('![') &&
        LatexFormulaWidget.containsMath(mainText)) {
      contentWidget = LatexFormulaWidget.buildMathAwareText(
        mainText,
        isDark: isDark,
        baseStyle: widget.baseStyle,
      );
    } else {
      contentWidget = _buildMarkdownBody(mainText, isDark);
    }

    if (hintText != null && hintText.trim().isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          contentWidget,
          const SizedBox(height: 16),
          _buildHintAccordion(hintText.trim(), isDark),
        ],
      );
    }

    return contentWidget;
  }

  Widget _buildMarkdownBody(String data, bool isDark) {
    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: widget.baseStyle ??
            TextStyle(
              fontSize: 18,
              height: 1.5,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
        code: TextStyle(
          fontFamily: 'monospace',
          backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          color: AppColors.primary,
          fontSize: 15,
        ),
        codeblockDecoration: BoxDecoration(
          color: isDark ? const Color(0xFF141C26) : const Color(0xFFEDF2F7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        blockquoteDecoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.primary, width: 4),
          ),
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      sizedImageBuilder: (config) {
        final uriStr = config.uri.toString();
        final alt = (config.alt ?? '').trim();
        final altLower = alt.toLowerCase();

        if (altLower.startsWith('audio') ||
            MarkdownCardView.isAudioPath(uriStr)) {
          final audioLabel = altLower.startsWith('audio:')
              ? alt.substring(6).trim()
              : (altLower == 'audio' ? '' : alt);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AudioAttachmentPlayer(source: uriStr, label: audioLabel),
          );
        }

        final occlusions = OcclusionRect.parseAlt(config.alt);
        final Widget imageWidget;
        if (uriStr.startsWith('http://') || uriStr.startsWith('https://')) {
          imageWidget = Image.network(
            uriStr,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.darkBorder,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.broken_image, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    AppLocalizations.of(context).tr('st_md_image_label', {
                      'alt': config.alt ?? '',
                    }),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        } else {
          imageWidget = Image.file(
            File(uriStr.replaceFirst('file://', '')),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(Icons.image, size: 40),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: occlusions.isEmpty
                ? imageWidget
                : _buildImageWithOcclusions(imageWidget, occlusions),
          ),
        );
      },
    );
  }

  Widget _buildImageWithOcclusions(
    Widget imageWidget,
    List<OcclusionRect> occlusions,
  ) {
    return Stack(
      children: [
        imageWidget,
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxW = constraints.maxWidth;
              final maxH = constraints.maxHeight;
              return Stack(
                children: [
                  for (int idx = 0; idx < occlusions.length; idx++)
                    Positioned(
                      left: occlusions[idx].x * maxW,
                      top: occlusions[idx].y * maxH,
                      width: occlusions[idx].w * maxW,
                      height: occlusions[idx].h * maxH,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            if (_revealedOcclusions.contains(idx)) {
                              _revealedOcclusions.remove(idx);
                            } else {
                              _revealedOcclusions.add(idx);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color:
                                (widget.isRevealed ||
                                    _revealedOcclusions.contains(idx))
                                ? AppColors.accent.withValues(alpha: 0.22)
                                : AppColors.primary.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color:
                                  (widget.isRevealed ||
                                      _revealedOcclusions.contains(idx))
                                  ? AppColors.accent
                                  : Colors.white,
                              width: 1.5,
                            ),
                          ),
                          child:
                              (widget.isRevealed ||
                                  _revealedOcclusions.contains(idx))
                              ? null
                              : const Center(
                                  child: Text(
                                    '?',
                                    style: TextStyle(
                                      color: Color(0xFF041E15),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildClozeContent(String text, bool isDark) {
    final regex = RegExp(r'\{\{(?:c\d+::)?(.+?)\}\}');
    final matches = regex.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text);
    }

    final spans = <InlineSpan>[];
    int lastIndex = 0;

    for (int i = 0; i < matches.length; i++) {
      final match = matches[i];
      if (match.start > lastIndex) {
        final segment = text.substring(lastIndex, match.start);
        if (LatexFormulaWidget.containsMath(segment)) {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: LatexFormulaWidget.buildMathAwareText(
                segment,
                isDark: isDark,
                baseStyle: widget.baseStyle,
              ),
            ),
          );
        } else {
          spans.add(
            TextSpan(
              text: segment,
              style: widget.baseStyle ??
                  TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
            ),
          );
        }
      }

      final clozeAnswer = match.group(1) ?? '';
      final isRevealed = widget.isRevealed || _revealedClozes.contains(i);

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            onTap: () {
              setState(() {
                if (_revealedClozes.contains(i)) {
                  _revealedClozes.remove(i);
                } else {
                  _revealedClozes.add(i);
                }
              });
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isRevealed
                    ? AppColors.accent.withValues(alpha: 0.2)
                    : AppColors.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isRevealed ? AppColors.accent : AppColors.primary,
                  width: 1.2,
                ),
              ),
              child: Text(
                isRevealed ? clozeAnswer : '[ ... ]',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isRevealed ? AppColors.accent : AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      );

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      final trailing = text.substring(lastIndex);
      if (LatexFormulaWidget.containsMath(trailing)) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: LatexFormulaWidget.buildMathAwareText(
              trailing,
              isDark: isDark,
              baseStyle: widget.baseStyle,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: trailing,
            style: widget.baseStyle ??
                TextStyle(
                  fontSize: 18,
                  height: 1.5,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
          ),
        );
      }
    }

    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildHintAccordion(String hint, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          leading: Icon(Icons.lightbulb_outline, color: AppColors.warning, size: 20),
          title: Text(
            AppLocalizations.of(context).tr('st_md_hint_title'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.warning,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  hint,
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline audio attachment card that plays local or network audio clips.
class AudioAttachmentPlayer extends StatefulWidget {
  final String source;
  final String? label;
  final bool compact;

  const AudioAttachmentPlayer({
    super.key,
    required this.source,
    this.label,
    this.compact = false,
  });

  @override
  State<AudioAttachmentPlayer> createState() => _AudioAttachmentPlayerState();
}

class _AudioAttachmentPlayerState extends State<AudioAttachmentPlayer> {
  VideoPlayerController? _controller;
  bool _isInitializing = false;
  bool _isPlaying = false;
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant AudioAttachmentPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _disposeController();
      _isPlaying = false;
      _hasError = false;
    }
  }

  void _disposeController() {
    _controller?.removeListener(_onControllerTick);
    _controller?.dispose();
    _controller = null;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  void _onControllerTick() {
    final ctrl = _controller;
    if (ctrl == null || !mounted) return;
    final val = ctrl.value;
    if (val.isInitialized &&
        _isPlaying &&
        !val.isPlaying &&
        val.duration > Duration.zero &&
        val.position >= val.duration) {
      setState(() => _isPlaying = false);
    }
  }

  Future<void> _togglePlay() async {
    if (_isInitializing) return;

    if (_isPlaying && _controller != null) {
      try {
        await _controller!.pause();
        await _controller!.seekTo(Duration.zero);
      } catch (_) {}
      if (mounted) {
        setState(() => _isPlaying = false);
      }
      return;
    }

    setState(() {
      _isInitializing = true;
      _hasError = false;
    });

    try {
      var ctrl = _controller;
      if (ctrl == null) {
        final isNetwork = widget.source.startsWith('http://') ||
            widget.source.startsWith('https://');
        ctrl = isNetwork
            ? VideoPlayerController.networkUrl(Uri.parse(widget.source))
            : VideoPlayerController.file(
                File(widget.source.replaceFirst('file://', '')),
              );
        ctrl.addListener(_onControllerTick);
        await ctrl.initialize();
        _controller = ctrl;
      }

      if (ctrl.value.duration > Duration.zero &&
          ctrl.value.position >= ctrl.value.duration) {
        await ctrl.seekTo(Duration.zero);
      }
      await ctrl.play();
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _isPlaying = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _isPlaying = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanLabel = widget.label?.trim() ?? '';
    final fallbackName = p.basename(
      widget.source.split('?').first.split('#').first,
    );
    final title = cleanLabel.isNotEmpty
        ? cleanLabel
        : (fallbackName.isNotEmpty
              ? fallbackName
              : l10n.tr('st_md_audio_default'));

    return InkWell(
      onTap: _togglePlay,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 10 : 12,
          vertical: widget.compact ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: _isPlaying
              ? AppColors.accent.withValues(alpha: isDark ? 0.2 : 0.12)
              : (isDark ? const Color(0xFF16202E) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isPlaying
                ? AppColors.accent
                : AppColors.accent.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _isInitializing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _isPlaying
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_fill_rounded,
                    size: widget.compact ? 24 : 28,
                    color: _isPlaying ? AppColors.error : AppColors.accent,
                  ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 13,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.compact ? 12 : 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _hasError
                        ? l10n.tr('st_md_audio_error')
                        : (_isPlaying
                              ? l10n.tr('st_md_audio_playing')
                              : l10n.tr('st_md_audio_tap')),
                    style: TextStyle(
                      fontSize: 11,
                      color: _hasError
                          ? AppColors.error
                          : (isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary),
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
