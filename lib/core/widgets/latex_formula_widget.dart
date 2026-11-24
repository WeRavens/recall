import 'package:flutter/material.dart';
import 'package:recall/core/theme/app_colors.dart';

class LatexFormulaWidget extends StatelessWidget {
  final String expression;
  final bool isDisplay;
  final bool isDark;
  final TextStyle? baseStyle;

  const LatexFormulaWidget({
    super.key,
    required this.expression,
    this.isDisplay = false,
    required this.isDark,
    this.baseStyle,
  });

  static final RegExp _mathDetectionRegex = RegExp(
    r'(\$\$[\s\S]+?\$\$|\$[^\$\n]+\$|\\\[[\s\S]+?\\\]|\\\([\s\S]+?\\\)|\\frac\b|\\dfrac\b|\\sqrt\b|\\ce\{|\\sum\b|\\int\b|\\begin\{)',
  );

  static final RegExp _mathSegmentRegex = RegExp(
    r'(\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]|\$[^\$\n]+\$|\\\([\s\S]+?\\\)|\\ce\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})',
  );

  static bool containsMath(String text) {
    return _mathDetectionRegex.hasMatch(text);
  }

  static Widget buildMathAwareText(
    String text, {
    required bool isDark,
    TextStyle? baseStyle,
  }) {
    final defaultStyle =
        baseStyle ??
        TextStyle(
          fontSize: 18,
          height: 1.5,
          color: isDark
              ? AppColors.darkTextPrimary
              : AppColors.lightTextPrimary,
        );

    final matches = _mathSegmentRegex.allMatches(text).toList();
    if (matches.isEmpty) {
      // Bare LaTeX command without $...$ delimiters (e.g. \frac{1}{2})
      if (_mathDetectionRegex.hasMatch(text)) {
        return LatexFormulaWidget(
          expression: text.trim(),
          isDisplay: true,
          isDark: isDark,
          baseStyle: defaultStyle,
        );
      }
      return Text(text, style: defaultStyle);
    }

    final spans = <InlineSpan>[];
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        final plain = text.substring(lastIndex, match.start);
        if (plain.isNotEmpty) {
          spans.add(TextSpan(text: plain, style: defaultStyle));
        }
      }

      final token = match.group(0) ?? '';
      bool isDisplay = false;
      String inner = token;

      if (token.startsWith(r'$$') && token.endsWith(r'$$') && token.length >= 4) {
        isDisplay = true;
        inner = token.substring(2, token.length - 2).trim();
      } else if (token.startsWith(r'\[') &&
          token.endsWith(r'\]') &&
          token.length >= 4) {
        isDisplay = true;
        inner = token.substring(2, token.length - 2).trim();
      } else if (token.startsWith(r'$') &&
          token.endsWith(r'$') &&
          token.length >= 2) {
        inner = token.substring(1, token.length - 1).trim();
      } else if (token.startsWith(r'\(') &&
          token.endsWith(r'\)') &&
          token.length >= 4) {
        inner = token.substring(2, token.length - 2).trim();
      }

      if (isDisplay) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: LatexFormulaWidget(
                  expression: inner,
                  isDisplay: true,
                  isDark: isDark,
                  baseStyle: defaultStyle,
                ),
              ),
            ),
          ),
        );
      } else {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: LatexFormulaWidget(
                expression: inner,
                isDisplay: false,
                isDark: isDark,
                baseStyle: defaultStyle,
              ),
            ),
          ),
        );
      }

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      final trailing = text.substring(lastIndex);
      if (trailing.isNotEmpty) {
        spans.add(TextSpan(text: trailing, style: defaultStyle));
      }
    }

    return RichText(text: TextSpan(children: spans));
  }

  @override
  Widget build(BuildContext context) {
    final textColor =
        baseStyle?.color ??
        (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);
    final fontSize = (baseStyle?.fontSize ?? 18.0) * (isDisplay ? 1.1 : 1.0);
    final mathStyle = TextStyle(
      fontSize: fontSize,
      color: textColor,
      fontWeight: FontWeight.w500,
      height: 1.25,
    );

    final widget = _parseSequence(expression.trim(), mathStyle, textColor);

    if (!isDisplay) return widget;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.primary.withValues(alpha: 0.16),
        ),
      ),
      child: widget,
    );
  }

  Widget _parseSequence(String input, TextStyle style, Color textColor) {
    final children = _parseTokens(input, style, textColor);
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    if (children.length == 1) {
      return children.first;
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.start,
      runSpacing: 4,
      children: children,
    );
  }

  List<Widget> _parseTokens(String input, TextStyle style, Color textColor) {
    final widgets = <Widget>[];
    int i = 0;

    while (i < input.length) {
      final ch = input[i];

      if (ch == ' ' || ch == '\n' || ch == '\t') {
        if (widgets.isNotEmpty) {
          widgets.add(SizedBox(width: (style.fontSize ?? 18) * 0.22));
        }
        while (i < input.length &&
            (input[i] == ' ' || input[i] == '\n' || input[i] == '\t')) {
          i++;
        }
        continue;
      }

      if (ch == '{') {
        final group = _readBraced(input, i);
        widgets.add(_parseSequence(group.content, style, textColor));
        i = group.nextIndex;
        continue;
      }

      if (ch == '^' || ch == '_') {
        final isSuper = ch == '^';
        final next = _readSingleAtom(input, i + 1);
        i = next.nextIndex;

        final scriptStyle = style.copyWith(
          fontSize: (style.fontSize ?? 18) * 0.72,
        );
        final scriptWidget = _parseSequence(next.content, scriptStyle, textColor);

        if (widgets.isNotEmpty) {
          final base = widgets.removeLast();
          widgets.add(
            _attachScript(base: base, script: scriptWidget, isSuper: isSuper),
          );
        } else {
          widgets.add(
            Transform.translate(
              offset: Offset(0, isSuper ? -5 : 4),
              child: scriptWidget,
            ),
          );
        }
        continue;
      }

      if (ch == r'\') {
        final cmdMatch = RegExp(r'^\\([a-zA-Z]+|.)').matchAsPrefix(input, i);
        if (cmdMatch != null) {
          final cmd = cmdMatch.group(1)!;
          i = cmdMatch.end;

          if (cmd == 'frac' || cmd == 'dfrac' || cmd == 'tfrac') {
            final numGroup = _readSingleAtom(input, i);
            final denGroup = _readSingleAtom(input, numGroup.nextIndex);
            i = denGroup.nextIndex;
            final fracStyle = style.copyWith(
              fontSize: (style.fontSize ?? 18) * 0.86,
            );
            widgets.add(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Center(
                          child: _parseSequence(
                            numGroup.content,
                            fracStyle,
                            textColor,
                          ),
                        ),
                      ),
                      Container(height: 1.4, color: textColor),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Center(
                          child: _parseSequence(
                            denGroup.content,
                            fracStyle,
                            textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
            continue;
          }

          if (cmd == 'sqrt') {
            String? rootDegree;
            int scan = _skipSpaces(input, i);
            if (scan < input.length && input[scan] == '[') {
              final closeIdx = input.indexOf(']', scan + 1);
              if (closeIdx != -1) {
                rootDegree = input.substring(scan + 1, closeIdx);
                i = closeIdx + 1;
              }
            }
            final radicand = _readSingleAtom(input, i);
            i = radicand.nextIndex;
            widgets.add(
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (rootDegree != null && rootDegree.isNotEmpty)
                    Transform.translate(
                      offset: const Offset(2, -7),
                      child: Text(
                        rootDegree,
                        style: style.copyWith(
                          fontSize: (style.fontSize ?? 18) * 0.58,
                        ),
                      ),
                    ),
                  Text(
                    '√',
                    style: style.copyWith(
                      fontSize: (style.fontSize ?? 18) * 1.15,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.only(left: 2, right: 3, top: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: textColor, width: 1.3),
                      ),
                    ),
                    child: _parseSequence(radicand.content, style, textColor),
                  ),
                ],
              ),
            );
            continue;
          }

          if (cmd == 'ce') {
            final chemGroup = _readSingleAtom(input, i);
            i = chemGroup.nextIndex;
            widgets.add(_buildChemistryWidget(chemGroup.content, style, textColor));
            continue;
          }

          if (cmd == 'begin') {
            final envGroup = _readSingleAtom(input, i);
            i = envGroup.nextIndex;
            final endMarker = '\\end{${envGroup.content}}';
            final endIdx = input.indexOf(endMarker, i);
            if (endIdx != -1) {
              final matrixBody = input.substring(i, endIdx);
              i = endIdx + endMarker.length;
              widgets.add(
                _buildMatrixWidget(
                  envGroup.content,
                  matrixBody,
                  style,
                  textColor,
                ),
              );
              continue;
            }
          }

          if (cmd == 'sum' ||
              cmd == 'prod' ||
              cmd == 'int' ||
              cmd == 'oint' ||
              cmd == 'lim') {
            final opSymbol = switch (cmd) {
              'sum' => '∑',
              'prod' => '∏',
              'int' => '∫',
              'oint' => '∮',
              _ => 'lim',
            };
            String? lower;
            String? upper;
            for (int pass = 0; pass < 2; pass++) {
              final scan = _skipSpaces(input, i);
              if (scan < input.length && input[scan] == '_') {
                final g = _readSingleAtom(input, scan + 1);
                lower = g.content;
                i = g.nextIndex;
              } else if (scan < input.length && input[scan] == '^') {
                final g = _readSingleAtom(input, scan + 1);
                upper = g.content;
                i = g.nextIndex;
              }
            }
            final limitStyle = style.copyWith(
              fontSize: (style.fontSize ?? 18) * 0.65,
            );
            widgets.add(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (upper != null)
                      _parseSequence(upper, limitStyle, textColor),
                    Text(
                      opSymbol,
                      style: style.copyWith(
                        fontSize: cmd == 'lim'
                            ? style.fontSize
                            : (style.fontSize ?? 18) * 1.25,
                      ),
                    ),
                    if (lower != null)
                      _parseSequence(lower, limitStyle, textColor),
                  ],
                ),
              ),
            );
            continue;
          }

          if (cmd == 'text' || cmd == 'mathrm' || cmd == 'mathbf') {
            final textGroup = _readSingleAtom(input, i);
            i = textGroup.nextIndex;
            widgets.add(
              Text(
                textGroup.content,
                style: style.copyWith(
                  fontWeight: cmd == 'mathbf'
                      ? FontWeight.w800
                      : FontWeight.normal,
                ),
              ),
            );
            continue;
          }

          if (cmd == 'left' || cmd == 'right') {
            final scan = _skipSpaces(input, i);
            if (scan < input.length) {
              final delim = input[scan];
              i = scan + 1;
              if (delim != '.') {
                widgets.add(Text(delim, style: style));
              }
            }
            continue;
          }

          final symbol = _latexSymbols[cmd];
          if (symbol != null) {
            widgets.add(Text(symbol, style: style));
            continue;
          }

          if (cmd == ',' || cmd == ';' || cmd == ':') {
            widgets.add(SizedBox(width: (style.fontSize ?? 18) * 0.18));
            continue;
          }

          widgets.add(Text(cmd, style: style));
          continue;
        }
      }

      // Plain character or number run until special delimiter
      final start = i;
      while (i < input.length &&
          input[i] != r'\' &&
          input[i] != '^' &&
          input[i] != '_' &&
          input[i] != '{' &&
          input[i] != '}' &&
          input[i] != ' ' &&
          input[i] != '\n' &&
          input[i] != '\t') {
        i++;
      }
      final word = input.substring(start, i);
      if (word.isNotEmpty) {
        widgets.add(Text(word, style: style));
      } else {
        i++;
      }
    }

    return widgets;
  }

  Widget _attachScript({
    required Widget base,
    required Widget script,
    required bool isSuper,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isSuper ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        base,
        Transform.translate(
          offset: Offset(0, isSuper ? -4 : 3),
          child: script,
        ),
      ],
    );
  }

  Widget _buildChemistryWidget(
    String formula,
    TextStyle style,
    Color textColor,
  ) {
    final normalized = formula
        .replaceAll('<->', ' ⇌ ')
        .replaceAll('<=>', ' ⇌ ')
        .replaceAll('->', ' → ');

    final children = <Widget>[];
    int i = 0;
    while (i < normalized.length) {
      final ch = normalized[i];
      if (ch == '^') {
        final atom = _readSingleAtom(normalized, i + 1);
        i = atom.nextIndex;
        children.add(
          Transform.translate(
            offset: const Offset(0, -5),
            child: Text(
              atom.content,
              style: style.copyWith(fontSize: (style.fontSize ?? 18) * 0.68),
            ),
          ),
        );
        continue;
      }

      // Numbers immediately following letters or ')' in chemical formulas become subscripts
      if (_isDigit(ch) &&
          i > 0 &&
          (_isLetterOrParen(normalized[i - 1]) || normalized[i - 1] == ']')) {
        final start = i;
        while (i < normalized.length && _isDigit(normalized[i])) {
          i++;
        }
        children.add(
          Transform.translate(
            offset: const Offset(0, 4),
            child: Text(
              normalized.substring(start, i),
              style: style.copyWith(fontSize: (style.fontSize ?? 18) * 0.7),
            ),
          ),
        );
        continue;
      }

      final start = i;
      i++;
      while (i < normalized.length &&
          normalized[i] != '^' &&
          !(_isDigit(normalized[i]) &&
              (_isLetterOrParen(normalized[i - 1]) ||
                  normalized[i - 1] == ']'))) {
        i++;
      }
      children.add(Text(normalized.substring(start, i), style: style));
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }

  Widget _buildMatrixWidget(
    String env,
    String body,
    TextStyle style,
    Color textColor,
  ) {
    final rows = body
        .split(r'\\')
        .map((r) => r.trim())
        .where((r) => r.isNotEmpty)
        .map((r) => r.split('&').map((c) => c.trim()).toList())
        .toList();

    if (rows.isEmpty) return const SizedBox.shrink();

    final cellStyle = style.copyWith(fontSize: (style.fontSize ?? 18) * 0.85);
    final leftBracket = env.startsWith('b')
        ? '['
        : env.startsWith('p')
        ? '('
        : env.startsWith('v')
        ? '|'
        : '';
    final rightBracket = env.startsWith('b')
        ? ']'
        : env.startsWith('p')
        ? ')'
        : env.startsWith('v')
        ? '|'
        : '';

    final matrixGrid = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int r = 0; r < rows.length; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int c = 0; c < rows[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  _parseSequence(rows[r][c], cellStyle, textColor),
                ],
              ],
            ),
          ),
      ],
    );

    if (leftBracket.isEmpty) return matrixGrid;

    final bracketScale = rows.length * 1.15;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          leftBracket,
          style: style.copyWith(
            fontSize: (style.fontSize ?? 18) * bracketScale,
            fontWeight: FontWeight.w300,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: matrixGrid,
        ),
        Text(
          rightBracket,
          style: style.copyWith(
            fontSize: (style.fontSize ?? 18) * bracketScale,
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  static bool _isLetterOrParen(String ch) {
    final code = ch.codeUnitAt(0);
    return (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122) ||
        ch == ')' ||
        ch == '}';
  }

  static int _skipSpaces(String s, int index) {
    int i = index;
    while (i < s.length && (s[i] == ' ' || s[i] == '\n' || s[i] == '\t')) {
      i++;
    }
    return i;
  }

  static _ParsedAtom _readSingleAtom(String s, int index) {
    final i = _skipSpaces(s, index);
    if (i >= s.length) return _ParsedAtom('', i);
    if (s[i] == '{') return _readBraced(s, i);
    if (s[i] == r'\') {
      final m = RegExp(r'^\\[a-zA-Z]+').matchAsPrefix(s, i);
      if (m != null) {
        return _ParsedAtom(m.group(0)!, m.end);
      }
    }
    return _ParsedAtom(s[i], i + 1);
  }

  static _ParsedAtom _readBraced(String s, int startIndex) {
    if (startIndex >= s.length || s[startIndex] != '{') {
      return _ParsedAtom('', startIndex);
    }
    int depth = 0;
    int i = startIndex;
    while (i < s.length) {
      if (s[i] == '{') {
        depth++;
      } else if (s[i] == '}') {
        depth--;
        if (depth == 0) {
          return _ParsedAtom(s.substring(startIndex + 1, i), i + 1);
        }
      }
      i++;
    }
    return _ParsedAtom(s.substring(startIndex + 1), s.length);
  }

  static const Map<String, String> _latexSymbols = {
    'alpha': 'α',
    'beta': 'β',
    'gamma': 'γ',
    'delta': 'δ',
    'epsilon': 'ε',
    'varepsilon': 'ε',
    'zeta': 'ζ',
    'eta': 'η',
    'theta': 'θ',
    'iota': 'ι',
    'kappa': 'κ',
    'lambda': 'λ',
    'mu': 'μ',
    'nu': 'ν',
    'xi': 'ξ',
    'pi': 'π',
    'rho': 'ρ',
    'sigma': 'σ',
    'tau': 'τ',
    'upsilon': 'υ',
    'phi': 'φ',
    'varphi': 'φ',
    'chi': 'χ',
    'psi': 'ψ',
    'omega': 'ω',
    'Gamma': 'Γ',
    'Delta': 'Δ',
    'Theta': 'Θ',
    'Lambda': 'Λ',
    'Xi': 'Ξ',
    'Pi': 'Π',
    'Sigma': 'Σ',
    'Phi': 'Φ',
    'Psi': 'Ψ',
    'Omega': 'Ω',
    'pm': '±',
    'mp': '∓',
    'times': '×',
    'div': '÷',
    'cdot': '·',
    'ast': '∗',
    'leq': '≤',
    'le': '≤',
    'geq': '≥',
    'ge': '≥',
    'neq': '≠',
    'ne': '≠',
    'approx': '≈',
    'equiv': '≡',
    'propto': '∝',
    'to': '→',
    'rightarrow': '→',
    'leftarrow': '←',
    'leftrightarrow': '↔',
    'Rightarrow': '⇒',
    'Leftarrow': '⇐',
    'Leftrightarrow': '⇔',
    'infty': '∞',
    'in': '∈',
    'notin': '∉',
    'subset': '⊂',
    'subseteq': '⊆',
    'cup': '∪',
    'cap': '∩',
    'emptyset': '∅',
    'forall': '∀',
    'exists': '∃',
    'partial': '∂',
    'nabla': '∇',
    'degree': '°',
    'circ': '°',
    'angle': '∠',
    'perp': '⊥',
    'parallel': '∥',
    'therefore': '∴',
    'because': '∵',
    'sin': 'sin',
    'cos': 'cos',
    'tan': 'tan',
    'log': 'log',
    'ln': 'ln',
    'exp': 'exp',
  };
}

class _ParsedAtom {
  final String content;
  final int nextIndex;

  const _ParsedAtom(this.content, this.nextIndex);
}
