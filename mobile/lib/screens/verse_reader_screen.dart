import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/atoms/kanha_atoms.dart';

class VerseReaderScreen extends StatefulWidget {
  const VerseReaderScreen({
    super.key,
    required this.allVerses,
    required this.initialIndex,
    this.chapterMap = const {},
  });

  final List<VerseItem> allVerses;
  final int initialIndex;
  final Map<int, ChapterItem> chapterMap;

  @override
  State<VerseReaderScreen> createState() => _VerseReaderScreenState();
}

class _VerseReaderScreenState extends State<VerseReaderScreen> {
  late int _index = widget.initialIndex.clamp(0, widget.allVerses.length - 1);
  bool _showTransliteration = true;

  VerseItem get _verse => widget.allVerses[_index];

  ChapterItem? get _chapter => widget.chapterMap[_verse.chapter];

  void _goTo(int nextIndex) {
    if (nextIndex < 0 || nextIndex >= widget.allVerses.length) return;
    setState(() => _index = nextIndex);
  }

  Future<void> _copyVerse() async {
    final v = _verse;
    final text = StringBuffer()
      ..writeln('Bhagavad Gita ${v.chapter}.${v.verse}')
      ..writeln()
      ..writeln(v.sanskrit);
    if (v.transliteration.isNotEmpty) {
      text
        ..writeln()
        ..writeln(v.transliteration);
    }
    text
      ..writeln()
      ..write(v.translation);

    await Clipboard.setData(ClipboardData(text: text.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied BG ${v.chapter}.${v.verse}'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: VrajColors.peacock,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = _verse;
    final chapter = _chapter;
    final hasPrev = _index > 0;
    final hasNext = _index < widget.allVerses.length - 1;
    final prevVerse = hasPrev ? widget.allVerses[_index - 1] : null;
    final nextVerse = hasNext ? widget.allVerses[_index + 1] : null;

    return Scaffold(
      backgroundColor: VrajColors.bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BG ${v.chapter}.${v.verse}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: VrajColors.ink,
              ),
            ),
            if (chapter != null)
              Text(
                'Chapter ${chapter.chapterNumber} · ${chapter.nameTransliterated}',
                style: const TextStyle(fontSize: 11.5, color: VrajColors.muted),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _showTransliteration ? 'Hide transliteration' : 'Show transliteration',
            onPressed: () => setState(() => _showTransliteration = !_showTransliteration),
            icon: Icon(
              _showTransliteration ? Icons.subtitles_rounded : Icons.subtitles_outlined,
              color: _showTransliteration ? VrajColors.peacock : VrajColors.muted,
            ),
          ),
          IconButton(
            tooltip: 'Copy verse',
            onPressed: _copyVerse,
            icon: const Icon(Icons.copy_rounded, size: 20, color: VrajColors.peacock),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: VrajColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: VrajColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0E241C15),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  VerseRefChip(reference: 'BG ${v.chapter}.${v.verse}'),
                  const SizedBox(height: 18),
                  const LotusDivider(),
                  const SizedBox(height: 20),
                  SelectableText(
                    v.sanskrit,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: VrajColors.ink,
                      height: 1.75,
                    ),
                  ),
                  if (_showTransliteration && v.transliteration.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: VrajColors.bg.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SelectableText(
                        v.transliteration,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontStyle: FontStyle.italic,
                          color: VrajColors.muted,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const LotusDivider(),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: VrajColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: VrajColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TRANSLATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: VrajColors.gold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    v.translation,
                    style: const TextStyle(
                      fontSize: 15,
                      color: VrajColors.ink,
                      height: 1.65,
                    ),
                  ),
                ],
              ),
            ),
            if (v.themes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: v.themes
                    .map(
                      (theme) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: VrajColors.goldSoft,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: VrajColors.border),
                        ),
                        child: Text(
                          theme,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: VrajColors.ink,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (v.sourceName.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Source: ${v.sourceName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, color: VrajColors.muted),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: VrajColors.surface,
          border: Border(top: BorderSide(color: VrajColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: hasPrev ? () => _goTo(_index - 1) : null,
                    style: TextButton.styleFrom(
                      foregroundColor: VrajColors.peacock,
                      alignment: Alignment.centerLeft,
                    ),
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    label: Text(
                      prevVerse != null ? '${prevVerse.chapter}.${prevVerse.verse}' : 'Start',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Text(
                  '${_index + 1} / ${widget.allVerses.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: VrajColors.muted,
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: hasNext ? () => _goTo(_index + 1) : null,
                    style: TextButton.styleFrom(
                      foregroundColor: VrajColors.peacock,
                      alignment: Alignment.centerRight,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          nextVerse != null ? '${nextVerse.chapter}.${nextVerse.verse}' : 'End',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, size: 22),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
