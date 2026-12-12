import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/poland_colors.dart';

enum CoachBlockType {
  heading,
  blockquote,
  codeBlock,
  table,
  checklist,
  bullet,
  numbered,
  divider,
  paragraph,
}

enum CoachSpanStyle {
  plain,
  bold,
  italic,
  boldItalic,
  strikethrough,
  code,
  link,
}

enum CoachTableAlign {
  start,
  center,
  end,
}

class CoachInlineSpan {
  final String text;
  final CoachSpanStyle style;
  final String? url;

  const CoachInlineSpan({
    required this.text,
    this.style = CoachSpanStyle.plain,
    this.url,
  });
}

class CoachTableData {
  final List<List<CoachInlineSpan>> headers;
  final List<String> rawHeaders;
  final List<CoachTableAlign> alignments;
  final List<List<List<CoachInlineSpan>>> rows;
  final List<List<String>> rawRows;

  const CoachTableData({
    required this.headers,
    required this.rawHeaders,
    required this.alignments,
    required this.rows,
    required this.rawRows,
  });

  int get columnCount => headers.length;

  /// Formats the table cleanly as tab-separated plain text for copying into notes/spreadsheets.
  String toPlainText() {
    final buf = StringBuffer();
    buf.writeln(rawHeaders.map(CoachRichTextParser.stripMarkdown).join(' | '));
    for (final row in rawRows) {
      buf.writeln(row.map(CoachRichTextParser.stripMarkdown).join(' | '));
    }
    return buf.toString().trim();
  }
}

class CoachTextBlock {
  final CoachBlockType type;
  final String rawText;
  final List<CoachInlineSpan> spans;
  final int headingLevel;
  final String marker;
  final int indentLevel;
  final bool checked;
  final String codeLanguage;
  final CoachTableData? table;

  const CoachTextBlock({
    required this.type,
    required this.rawText,
    this.spans = const [],
    this.headingLevel = 0,
    this.marker = '',
    this.indentLevel = 0,
    this.checked = false,
    this.codeLanguage = '',
    this.table,
  });
}

/// Pure, zero-dependency full Markdown + BiDi (RTL Persian / LTR target-language) parser
/// designed specifically for Ora (Smart Coach) teaching messages:
/// - Tables (GFM pipe tables with alignments & inline styles)
/// - Fenced copyable snippet / code blocks (```lang ... ```)
/// - Blockquote / example callout cards (`> ...`)
/// - Headings (`#`..`####`), bullet/numbered lists (including nested), checklists (`- [x]`)
/// - Inline **bold**, *italic*, ***bold-italic***, ~~strikethrough~~, `code`, [links](url)
/// - Unicode LRI/PDI isolation so embedded English/LTR punctuation (`?`, `!`, `.`) never flips in RTL
class CoachRichTextParser {
  CoachRichTextParser._();

  static const String lri = '\u2066'; // Left-to-Right Isolate
  static const String pdi = '\u2069'; // Pop Directional Isolate

  static final RegExp _rtlScriptRegex =
      RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]');
  static final RegExp _ltrLetterRegex = RegExp(
    r'[A-Za-z\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF\u0531-\u058F\u4E00-\u9FFF]',
  );

  // Matches contiguous LTR target-language phrases (Latin, extended Latin, Greek, Cyrillic,
  // Armenian, CJK) including internal spaces, digits, apostrophes, slashes, and trailing
  // punctuation (. ? ! , : ; ') so punctuation never flips backwards inside RTL Persian lines.
  static final RegExp _ltrPhraseRegex = RegExp(
    r'''(?:\((?=[A-Za-z\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF\u0531-\u058F\u4E00-\u9FFF]))?[A-Za-z\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF\u0531-\u058F\u4E00-\u9FFF](?:[A-Za-z0-9\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF\u0531-\u058F\u4E00-\u9FFF\s'\u2019\-/.,?!:;]*[A-Za-z0-9\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF\u0531-\u058F\u4E00-\u9FFF.,?!;:'\u2019\)])?''',
  );

  static final RegExp _fenceStartRegex = RegExp(r'^```([A-Za-z0-9_+\-#.]*)\s*$');
  static final RegExp _headingRegex = RegExp(r'^(#{1,4})\s+(.+)$');
  static final RegExp _blockquoteRegex = RegExp(r'^>\s?(.*)$');
  static final RegExp _checklistRegex = RegExp(r'^(\s*)(?:[-*•])\s+\[([ xX✓✔])\]\s+(.+)$');
  static final RegExp _bulletRegex = RegExp(r'^(\s*)(?:[-*•])\s+(.+)$');
  static final RegExp _numberedRegex = RegExp(r'^(\s*)([0-9۰-۹]+)[.)]\s+(.+)$');
  static final RegExp _dividerRegex = RegExp(r'^(?:[-*_]\s*){3,}$');
  static final RegExp _tableSepCellRegex = RegExp(r'^:?-{2,}:?$');

  // Inline markdown tokens:
  // 1: ***boldItalic***
  // 2: **bold**
  // 3: __bold__
  // 4: ~~strikethrough~~
  // 5: `code`
  // 6,7: [label](url)
  // 8: *italic*
  // 9: _italic_ (only when surrounded by whitespace/punctuation boundaries, not snake_case)
  static final RegExp _inlineTokenRegex = RegExp(
    r'\*\*\*([^\*\n]+?)\*\*\*|\*\*([^\*\n]+?)\*\*|__([^_\n]+?)__|~~([^~\n]+?)~~|`([^`\n]+?)`|\[([^\]\n]+?)\]\((https?://[^\s)]+)\)|\*([^\*\n]+?)\*|(?<![A-Za-z0-9\u0600-\u06FF])_([^_\n]+?)_(?![A-Za-z0-9\u0600-\u06FF])',
  );

  /// Returns true if [text] contains any Persian/Arabic RTL letters.
  static bool containsRtl(String text) => _rtlScriptRegex.hasMatch(text);

  /// Returns true if [text] has LTR target-language letters and NO RTL Persian/Arabic letters.
  static bool isPureLtrLine(String text) =>
      _ltrLetterRegex.hasMatch(text) && !containsRtl(text);

  /// Wraps embedded LTR phrases (and their attached punctuation like `?`, `!`, `.`) inside
  /// Unicode Left-to-Right Isolate (`\u2066...\u2069`) when the surrounding paragraph is RTL.
  static String isolateLtrInRtl(String text, {bool paragraphIsRtl = true}) {
    if (!paragraphIsRtl || text.isEmpty || !_ltrLetterRegex.hasMatch(text)) {
      return text;
    }
    return text.replaceAllMapped(_ltrPhraseRegex, (m) {
      var phrase = m.group(0) ?? '';
      if (phrase.isEmpty) return phrase;

      var trailingSpaces = '';
      while (phrase.endsWith(' ')) {
        trailingSpaces = ' $trailingSpaces';
        phrase = phrase.substring(0, phrase.length - 1);
      }
      var trailingParen = '';
      if (phrase.endsWith(')') && !phrase.contains('(')) {
        trailingParen = ')';
        phrase = phrase.substring(0, phrase.length - 1);
      }
      if (phrase.isEmpty) return m.group(0) ?? '';
      return '$lri$phrase$pdi$trailingParen$trailingSpaces';
    });
  }

  /// Parses inline Markdown spans cleanly and removes stray unmatched `**` / `~~` markers.
  static List<CoachInlineSpan> parseInline(
    String raw, {
    bool paragraphIsRtl = true,
  }) {
    if (raw.isEmpty) return const [];
    final spans = <CoachInlineSpan>[];
    var cursor = 0;

    void push(String segment, CoachSpanStyle style, {String? url}) {
      final cleaned = segment.replaceAll('**', '').replaceAll('~~', '');
      if (cleaned.isEmpty) return;
      final bidiSafe = isolateLtrInRtl(cleaned, paragraphIsRtl: paragraphIsRtl);
      spans.add(CoachInlineSpan(text: bidiSafe, style: style, url: url));
    }

    for (final match in _inlineTokenRegex.allMatches(raw)) {
      if (match.start > cursor) {
        push(raw.substring(cursor, match.start), CoachSpanStyle.plain);
      }
      if (match.group(1) != null) {
        push(match.group(1)!, CoachSpanStyle.boldItalic);
      } else if (match.group(2) != null) {
        push(match.group(2)!, CoachSpanStyle.bold);
      } else if (match.group(3) != null) {
        push(match.group(3)!, CoachSpanStyle.bold);
      } else if (match.group(4) != null) {
        push(match.group(4)!, CoachSpanStyle.strikethrough);
      } else if (match.group(5) != null) {
        push(match.group(5)!, CoachSpanStyle.code);
      } else if (match.group(6) != null) {
        push(match.group(6)!, CoachSpanStyle.link, url: match.group(7));
      } else if (match.group(8) != null) {
        push(match.group(8)!, CoachSpanStyle.italic);
      } else if (match.group(9) != null) {
        push(match.group(9)!, CoachSpanStyle.italic);
      }
      cursor = match.end;
    }

    if (cursor < raw.length) {
      push(raw.substring(cursor), CoachSpanStyle.plain);
    }

    return spans;
  }

  static List<String> _splitTableRow(String line) {
    var trimmed = line.trim();
    if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
    if (trimmed.endsWith('|') && !trimmed.endsWith(r'\|')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    final cells = <String>[];
    final buf = StringBuffer();
    for (var i = 0; i < trimmed.length; i++) {
      if (trimmed[i] == r'\' && i + 1 < trimmed.length && trimmed[i + 1] == '|') {
        buf.write('|');
        i++;
      } else if (trimmed[i] == '|') {
        cells.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(trimmed[i]);
      }
    }
    cells.add(buf.toString().trim());
    return cells;
  }

  static List<CoachTableAlign>? _tryParseTableSeparator(String line, int expectedCols) {
    if (!line.contains('|') && !line.contains('-')) return null;
    final rawCells = _splitTableRow(line);
    if (rawCells.length < 2) return null;
    final aligns = <CoachTableAlign>[];
    for (final c in rawCells) {
      final norm = c.replaceAll(' ', '');
      if (!_tableSepCellRegex.hasMatch(norm)) return null;
      final startsColon = norm.startsWith(':');
      final endsColon = norm.endsWith(':');
      if (startsColon && endsColon) {
        aligns.add(CoachTableAlign.center);
      } else if (endsColon) {
        aligns.add(CoachTableAlign.end);
      } else {
        aligns.add(CoachTableAlign.start);
      }
    }
    if (expectedCols > 0 && aligns.length != expectedCols) {
      // Allow slight mismatch if the model omitted a trailing pipe on one line
      while (aligns.length < expectedCols) {
        aligns.add(CoachTableAlign.start);
      }
      if (aligns.length > expectedCols) {
        return aligns.sublist(0, expectedCols);
      }
    }
    return aligns;
  }

  static bool _looksLikeTableRow(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || !trimmed.contains('|')) return false;
    final cells = _splitTableRow(trimmed);
    return cells.length >= 2;
  }

  static int _computeIndentLevel(String leadingSpaces) {
    if (leadingSpaces.isEmpty) return 0;
    final expanded = leadingSpaces.replaceAll('\t', '  ').length;
    return (expanded ~/ 2).clamp(0, 3);
  }

  /// Parses full message text into structured teaching blocks (tables, copyable fenced blocks,
  /// headings, callout quotes, checklists, bullets, numbered lists, dividers, paragraphs).
  static List<CoachTextBlock> parseBlocks(String rawText) {
    final normalized = rawText.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];

    final lines = normalized.split('\n');
    final blocks = <CoachTextBlock>[];
    final quoteBuffer = <String>[];

    void flushQuote() {
      if (quoteBuffer.isEmpty) return;
      final joined = quoteBuffer.join('\n').trim();
      quoteBuffer.clear();
      if (joined.isEmpty) return;
      final isRtl = !isPureLtrLine(joined);
      blocks.add(
        CoachTextBlock(
          type: CoachBlockType.blockquote,
          rawText: joined,
          spans: parseInline(joined, paragraphIsRtl: isRtl),
        ),
      );
    }

    var i = 0;
    while (i < lines.length) {
      final rawLine = lines[i];
      final line = rawLine.trim();

      if (line.isEmpty) {
        flushQuote();
        i++;
        continue;
      }

      // 1. Fenced code / copyable snippet block: ```lang ... ```
      final fenceMatch = _fenceStartRegex.firstMatch(line);
      if (fenceMatch != null) {
        flushQuote();
        final lang = (fenceMatch.group(1) ?? '').trim();
        final codeLines = <String>[];
        i++;
        while (i < lines.length) {
          if (lines[i].trim().startsWith('```')) {
            i++;
            break;
          }
          codeLines.add(lines[i]);
          i++;
        }
        final codeBody = codeLines.join('\n').trimRight();
        if (codeBody.trim().isNotEmpty) {
          blocks.add(
            CoachTextBlock(
              type: CoachBlockType.codeBlock,
              rawText: codeBody,
              codeLanguage: lang,
            ),
          );
        }
        continue;
      }

      // 2. Blockquote lines (`> ...`)
      final qMatch = _blockquoteRegex.firstMatch(line);
      if (qMatch != null) {
        quoteBuffer.add((qMatch.group(1) ?? '').trim());
        i++;
        continue;
      }
      flushQuote();

      // 3. Markdown Table (header row + separator row + body rows)
      if (i + 1 < lines.length && _looksLikeTableRow(line)) {
        final headerRawCells = _splitTableRow(line);
        final aligns = _tryParseTableSeparator(lines[i + 1].trim(), headerRawCells.length);
        if (aligns != null && headerRawCells.length >= 2) {
          final colCount = headerRawCells.length;
          final parsedHeaders = headerRawCells
              .map((cell) => parseInline(cell, paragraphIsRtl: !isPureLtrLine(cell)))
              .toList(growable: false);
          final parsedRows = <List<List<CoachInlineSpan>>>[];
          final rawRows = <List<String>>[];

          i += 2;
          while (i < lines.length && _looksLikeTableRow(lines[i])) {
            final rowCells = _splitTableRow(lines[i]);
            final normalizedCells = List<String>.generate(
              colCount,
              (idx) => idx < rowCells.length ? rowCells[idx] : '',
              growable: false,
            );
            rawRows.add(normalizedCells);
            parsedRows.add(
              normalizedCells
                  .map((cell) => parseInline(cell, paragraphIsRtl: !isPureLtrLine(cell)))
                  .toList(growable: false),
            );
            i++;
          }

          final tableData = CoachTableData(
            headers: parsedHeaders,
            rawHeaders: headerRawCells,
            alignments: aligns,
            rows: parsedRows,
            rawRows: rawRows,
          );
          blocks.add(
            CoachTextBlock(
              type: CoachBlockType.table,
              rawText: tableData.toPlainText(),
              table: tableData,
            ),
          );
          continue;
        }
      }

      // 4. Horizontal divider (`---`, `***`)
      if (_dividerRegex.hasMatch(line)) {
        blocks.add(const CoachTextBlock(type: CoachBlockType.divider, rawText: ''));
        i++;
        continue;
      }

      // 5. Headings (`#`..`####`)
      final hMatch = _headingRegex.firstMatch(line);
      if (hMatch != null) {
        final content = (hMatch.group(2) ?? '').trim();
        final isRtl = !isPureLtrLine(content);
        blocks.add(
          CoachTextBlock(
            type: CoachBlockType.heading,
            rawText: content,
            headingLevel: (hMatch.group(1) ?? '#').length,
            spans: parseInline(content, paragraphIsRtl: isRtl),
          ),
        );
        i++;
        continue;
      }

      // 6. Checklist (`- [x] ...`, `- [ ] ...`)
      final chkMatch = _checklistRegex.firstMatch(rawLine);
      if (chkMatch != null) {
        final indent = _computeIndentLevel(chkMatch.group(1) ?? '');
        final mark = (chkMatch.group(2) ?? '').trim();
        final content = (chkMatch.group(3) ?? '').trim();
        final isRtl = !isPureLtrLine(content);
        blocks.add(
          CoachTextBlock(
            type: CoachBlockType.checklist,
            rawText: content,
            indentLevel: indent,
            checked: mark.isNotEmpty,
            spans: parseInline(content, paragraphIsRtl: isRtl),
          ),
        );
        i++;
        continue;
      }

      // 7. Numbered list (`1. ...`, `۲. ...`)
      final nMatch = _numberedRegex.firstMatch(rawLine);
      if (nMatch != null) {
        final indent = _computeIndentLevel(nMatch.group(1) ?? '');
        final marker = (nMatch.group(2) ?? '1').trim();
        final content = (nMatch.group(3) ?? '').trim();
        final isRtl = !isPureLtrLine(content);
        blocks.add(
          CoachTextBlock(
            type: CoachBlockType.numbered,
            rawText: content,
            indentLevel: indent,
            marker: '$marker.',
            spans: parseInline(content, paragraphIsRtl: isRtl),
          ),
        );
        i++;
        continue;
      }

      // 8. Bullet list (`- `, `* `, `• `)
      final bMatch = _bulletRegex.firstMatch(rawLine);
      if (bMatch != null) {
        final indent = _computeIndentLevel(bMatch.group(1) ?? '');
        final content = (bMatch.group(2) ?? '').trim();
        final isRtl = !isPureLtrLine(content);
        blocks.add(
          CoachTextBlock(
            type: CoachBlockType.bullet,
            rawText: content,
            indentLevel: indent,
            marker: indent > 0 ? '◦' : '•',
            spans: parseInline(content, paragraphIsRtl: isRtl),
          ),
        );
        i++;
        continue;
      }

      // 9. Normal paragraph
      final isRtl = !isPureLtrLine(line);
      blocks.add(
        CoachTextBlock(
          type: CoachBlockType.paragraph,
          rawText: line,
          spans: parseInline(line, paragraphIsRtl: isRtl),
        ),
      );
      i++;
    }

    flushQuote();
    return blocks;
  }

  /// Strips Markdown syntax cleanly for plain-text clipboard copy, TTS playback,
  /// and single-line conversation list previews.
  static String stripMarkdown(String raw) {
    if (raw.trim().isEmpty) return '';
    return raw
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'^```[A-Za-z0-9_+\-#.]*\s*$', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*\|?(?:\s*:?-{2,}:?\s*\|)+\s*:?-{2,}:?\s*\|?\s*$', multiLine: true), '')
        .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*•]\s+\[[ xX✓✔]\]\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*•]\s+', multiLine: true), '')
        .replaceAllMapped(RegExp(r'\[([^\]\n]+?)\]\(https?://[^\s)]+\)'), (m) => m.group(1) ?? '')
        .replaceAll('***', '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('~~', '')
        .replaceAll('`', '')
        .replaceAllMapped(RegExp(r'\*([^\*\n]+?)\*'), (m) => m.group(1) ?? '')
        .replaceAllMapped(
          RegExp(r'(?<![A-Za-z0-9\u0600-\u06FF])_([^_\n]+?)_(?![A-Za-z0-9\u0600-\u06FF])'),
          (m) => m.group(1) ?? '',
        )
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  /// Picks the best target-language line for TTS pronunciation (e.g., an English example
  /// inside a blockquote or snippet block) before falling back to the first clean line.
  static String extractBestSpeechText(String raw) {
    final blocks = parseBlocks(raw);
    for (final b in blocks) {
      if (b.type == CoachBlockType.blockquote || b.type == CoachBlockType.codeBlock) {
        final clean = stripMarkdown(b.rawText);
        if (isPureLtrLine(clean)) return clean;
      }
    }
    for (final b in blocks) {
      if (b.type == CoachBlockType.paragraph ||
          b.type == CoachBlockType.bullet ||
          b.type == CoachBlockType.numbered) {
        final clean = stripMarkdown(b.rawText);
        if (isPureLtrLine(clean)) return clean;
      }
    }
    final plain = stripMarkdown(raw);
    return plain
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => plain);
  }
}

/// Compact reusable copy button with instant "کپی شد" visual confirmation.
class CoachCopyActionButton extends StatefulWidget {
  final String textToCopy;
  final String label;
  final String copiedLabel;
  final Color foregroundColor;
  final bool compact;

  const CoachCopyActionButton({
    super.key,
    required this.textToCopy,
    this.label = 'کپی',
    this.copiedLabel = 'کپی شد',
    required this.foregroundColor,
    this.compact = false,
  });

  @override
  State<CoachCopyActionButton> createState() => _CoachCopyActionButtonState();
}

class _CoachCopyActionButtonState extends State<CoachCopyActionButton> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCopy() async {
    final payload = widget.textToCopy.trim();
    if (payload.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _handleCopy,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 6 : 7,
          vertical: widget.compact ? 3 : 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _copied ? Icons.check_rounded : Icons.content_copy_rounded,
              size: widget.compact ? 14 : 15,
              color: widget.foregroundColor,
            ),
            const SizedBox(width: 4),
            Text(
              _copied ? widget.copiedLabel : widget.label,
              style: context.tt.labelSmall?.copyWith(
                color: widget.foregroundColor,
                fontWeight: FontWeight.w700,
                fontSize: widget.compact ? 11 : 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders Smart Coach ("Ora") messages cleanly as rich, BiDi-correct teacher typography:
/// - Markdown Tables (scrollable, bordered, header-tinted, with one-tap copy)
/// - Copyable fenced code/template blocks (` ```...``` `) with header & copy button
/// - Example callout boxes (`> ...`) with one-tap copy & optional speak button
/// - Headings, checklists, nested bullets/numbered lists, bold, italic, strikethrough, inline code, links
/// - Automatic LTR-in-RTL punctuation isolation (zero flipped `?`, `!`, `.` or raw `**` leaks)
class CoachFormattedText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;
  final Color textColor;
  final Color mutedColor;
  final Color quoteBackgroundColor;
  final Color quoteBorderColor;
  final Color codeBackgroundColor;
  final void Function(String text)? onSpeakSnippet;

  const CoachFormattedText({
    super.key,
    required this.text,
    required this.baseStyle,
    required this.textColor,
    required this.mutedColor,
    required this.quoteBackgroundColor,
    required this.quoteBorderColor,
    required this.codeBackgroundColor,
    this.onSpeakSnippet,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = CoachRichTextParser.parseBlocks(text);
    final effectiveBase = (baseStyle ?? context.tt.bodyMedium ?? const TextStyle(fontSize: 14.5))
        .copyWith(color: textColor, height: 1.6);

    if (blocks.isEmpty) {
      return Text(text.trim(), style: effectiveBase);
    }

    final children = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (i > 0) {
        final prev = blocks[i - 1];
        final isTightList = (block.type == CoachBlockType.bullet ||
                block.type == CoachBlockType.numbered ||
                block.type == CoachBlockType.checklist) &&
            (prev.type == CoachBlockType.bullet ||
                prev.type == CoachBlockType.numbered ||
                prev.type == CoachBlockType.checklist);
        children.add(SizedBox(height: isTightList ? 6 : 10));
      }
      children.add(_buildBlock(context, block, effectiveBase));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _buildBlock(BuildContext context, CoachTextBlock block, TextStyle base) {
    final isPureLtr = CoachRichTextParser.isPureLtrLine(block.rawText);
    final dir = isPureLtr ? TextDirection.ltr : TextDirection.rtl;

    switch (block.type) {
      case CoachBlockType.divider:
        return Divider(
          height: 8,
          thickness: 1,
          color: quoteBorderColor.withValues(alpha: 0.7),
        );

      case CoachBlockType.heading:
        final headingStyle = base.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: (base.fontSize ?? 14.5) + (block.headingLevel <= 2 ? 1.5 : 0.5),
          height: 1.45,
        );
        return _buildRichText(block.spans, headingStyle, dir);

      case CoachBlockType.blockquote:
        final plainQuote = CoachRichTextParser.stripMarkdown(block.rawText);
        return Container(
          decoration: BoxDecoration(
            color: quoteBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: quoteBorderColor.withValues(alpha: 0.75),
              width: 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: quoteBorderColor, width: 3.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildRichText(
                    block.spans,
                    base.copyWith(fontWeight: FontWeight.w600, height: 1.55),
                    dir,
                  ),
                  if (plainQuote.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CoachCopyActionButton(
                          textToCopy: plainQuote,
                          foregroundColor: mutedColor,
                          compact: true,
                        ),
                        if (onSpeakSnippet != null && isPureLtr) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => onSpeakSnippet!(plainQuote),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.volume_up_rounded, size: 14, color: mutedColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    'تلفظ',
                                    style: context.tt.labelSmall?.copyWith(
                                      color: mutedColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

      case CoachBlockType.codeBlock:
        final label = _formatCodeLabel(block.codeLanguage);
        final codeIsLtr = CoachRichTextParser.isPureLtrLine(block.rawText) ||
            !CoachRichTextParser.containsRtl(block.rawText);
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: codeBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: quoteBorderColor.withValues(alpha: 0.85),
              width: 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: quoteBorderColor.withValues(alpha: 0.22),
                    border: Border(
                      bottom: BorderSide(color: quoteBorderColor.withValues(alpha: 0.6), width: 1),
                    ),
                  ),
                  child: Row(
                  children: [
                    Icon(Icons.article_outlined, size: 14, color: mutedColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelSmall?.copyWith(
                          color: mutedColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (onSpeakSnippet != null && codeIsLtr) ...[
                      InkWell(
                        onTap: () => onSpeakSnippet!(block.rawText.trim()),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.volume_up_rounded, size: 14, color: mutedColor),
                              const SizedBox(width: 3),
                              Text(
                                'تلفظ',
                                style: context.tt.labelSmall?.copyWith(
                                  color: mutedColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                    CoachCopyActionButton(
                      textToCopy: block.rawText,
                      foregroundColor: textColor,
                      compact: true,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    block.rawText,
                    textDirection: codeIsLtr ? TextDirection.ltr : TextDirection.rtl,
                    style: base.copyWith(
                      fontSize: (base.fontSize ?? 14.5) - 0.5,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              ],
            ),
          ),
        );

      case CoachBlockType.table:
        final table = block.table!;
        return _buildTableCard(context, table, base);

      case CoachBlockType.checklist:
        final indentPx = block.indentLevel * 16.0;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: indentPx),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 3, end: 8),
                child: Icon(
                  block.checked
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 16,
                  color: block.checked ? textColor : mutedColor,
                ),
              ),
              Flexible(
                child: _buildRichText(
                  block.spans,
                  block.checked
                      ? base.copyWith(
                          color: mutedColor,
                          decoration: TextDecoration.lineThrough,
                        )
                      : base,
                  dir,
                ),
              ),
            ],
          ),
        );

      case CoachBlockType.bullet:
      case CoachBlockType.numbered:
        final indentPx = block.indentLevel * 16.0;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: indentPx),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 1, end: 8),
                child: Text(
                  block.marker,
                  style: base.copyWith(
                    fontWeight: FontWeight.w800,
                    color: mutedColor,
                    height: 1.5,
                  ),
                ),
              ),
              Flexible(
                child: _buildRichText(block.spans, base, dir),
              ),
            ],
          ),
        );

      case CoachBlockType.paragraph:
        return _buildRichText(block.spans, base, dir);
    }
  }

  Widget _buildTableCard(BuildContext context, CoachTableData table, TextStyle base) {
    final cellStyle = base.copyWith(
      fontSize: (base.fontSize ?? 14.5) - 1.0,
      height: 1.45,
    );
    final headerStyle = cellStyle.copyWith(fontWeight: FontWeight.w800);

    TextAlign toTextAlign(CoachTableAlign align, TextDirection cellDir) {
      switch (align) {
        case CoachTableAlign.center:
          return TextAlign.center;
        case CoachTableAlign.end:
          return TextAlign.end;
        case CoachTableAlign.start:
          return cellDir == TextDirection.ltr ? TextAlign.left : TextAlign.right;
      }
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: quoteBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: quoteBorderColor.withValues(alpha: 0.85),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: quoteBorderColor.withValues(alpha: 0.2),
                border: Border(
                  bottom: BorderSide(color: quoteBorderColor.withValues(alpha: 0.6), width: 1),
                ),
              ),
              child: Row(
              children: [
                Icon(Icons.table_chart_outlined, size: 14, color: mutedColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'جدول آموزشی',
                    style: context.tt.labelSmall?.copyWith(
                      color: mutedColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
                CoachCopyActionButton(
                  textToCopy: table.toPlainText(),
                  label: 'کپی جدول',
                  copiedLabel: 'کپی شد',
                  foregroundColor: textColor,
                  compact: true,
                ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder.symmetric(
                  inside: BorderSide(
                    color: quoteBorderColor.withValues(alpha: 0.55),
                    width: 1,
                  ),
                ),
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: quoteBorderColor.withValues(alpha: 0.16),
                    ),
                    children: List.generate(table.columnCount, (colIdx) {
                      final raw = table.rawHeaders[colIdx];
                      final cellDir = CoachRichTextParser.isPureLtrLine(raw)
                          ? TextDirection.ltr
                          : TextDirection.rtl;
                      final align = colIdx < table.alignments.length
                          ? table.alignments[colIdx]
                          : CoachTableAlign.start;
                      return ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 72, maxWidth: 210),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: _buildRichText(
                            table.headers[colIdx],
                            headerStyle,
                            cellDir,
                            textAlign: toTextAlign(align, cellDir),
                          ),
                        ),
                      );
                    }),
                  ),
                  for (var rowIdx = 0; rowIdx < table.rows.length; rowIdx++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: rowIdx.isOdd
                            ? quoteBorderColor.withValues(alpha: 0.08)
                            : Colors.transparent,
                      ),
                      children: List.generate(table.columnCount, (colIdx) {
                        final raw = table.rawRows[rowIdx][colIdx];
                        final cellDir = CoachRichTextParser.isPureLtrLine(raw)
                            ? TextDirection.ltr
                            : TextDirection.rtl;
                        final align = colIdx < table.alignments.length
                            ? table.alignments[colIdx]
                            : CoachTableAlign.start;
                        return ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 72, maxWidth: 210),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            child: _buildRichText(
                              table.rows[rowIdx][colIdx],
                              cellStyle,
                              cellDir,
                              textAlign: toTextAlign(align, cellDir),
                            ),
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  String _formatCodeLabel(String rawLang) {
    final norm = rawLang.trim().toLowerCase();
    if (norm.isEmpty || norm == 'text' || norm == 'txt' || norm == 'plain') {
      return 'متن آماده کپی';
    }
    return rawLang.trim().toUpperCase();
  }

  Widget _buildRichText(
    List<CoachInlineSpan> spans,
    TextStyle base,
    TextDirection dir, {
    TextAlign textAlign = TextAlign.start,
  }) {
    final inlineSpans = spans.map<InlineSpan>((s) {
      switch (s.style) {
        case CoachSpanStyle.plain:
          return TextSpan(text: s.text, style: base);
        case CoachSpanStyle.bold:
          return TextSpan(
            text: s.text,
            style: base.copyWith(fontWeight: FontWeight.w800),
          );
        case CoachSpanStyle.italic:
          final hasRtl = CoachRichTextParser.containsRtl(s.text);
          return TextSpan(
            text: s.text,
            style: hasRtl
                ? base.copyWith(color: mutedColor, fontWeight: FontWeight.w500)
                : base.copyWith(fontStyle: FontStyle.italic),
          );
        case CoachSpanStyle.boldItalic:
          final hasRtl = CoachRichTextParser.containsRtl(s.text);
          return TextSpan(
            text: s.text,
            style: hasRtl
                ? base.copyWith(fontWeight: FontWeight.w800, color: mutedColor)
                : base.copyWith(fontWeight: FontWeight.w800, fontStyle: FontStyle.italic),
          );
        case CoachSpanStyle.strikethrough:
          return TextSpan(
            text: s.text,
            style: base.copyWith(
              color: mutedColor,
              decoration: TextDecoration.lineThrough,
              decorationThickness: 1.6,
            ),
          );
        case CoachSpanStyle.code:
          return TextSpan(
            text: ' ${s.text} ',
            style: base.copyWith(
              fontWeight: FontWeight.w700,
              backgroundColor: codeBackgroundColor,
            ),
          );
        case CoachSpanStyle.link:
          return TextSpan(
            text: s.text,
            style: base.copyWith(
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
          );
      }
    }).toList(growable: false);

    return Text.rich(
      TextSpan(children: inlineSpans),
      textDirection: dir,
      textAlign: textAlign,
    );
  }
}
