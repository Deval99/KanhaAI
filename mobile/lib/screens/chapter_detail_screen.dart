import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import 'verse_reader_screen.dart';

class ChapterDetailScreen extends StatefulWidget {
  const ChapterDetailScreen({
    super.key,
    required this.chapter,
    required this.chapterVerses,
    required this.allVerses,
    required this.chapterMap,
    this.lang = 'en',
  });

  final ChapterItem chapter;
  final List<VerseItem> chapterVerses;
  final List<VerseItem> allVerses;
  final Map<int, ChapterItem> chapterMap;
  final String lang;

  @override
  State<ChapterDetailScreen> createState() => _ChapterDetailScreenState();
}

class _ChapterDetailScreenState extends State<ChapterDetailScreen> {
  bool _summaryExpanded = false;

  void _openVerse(VerseItem verse) {
    final globalIdx = widget.allVerses.indexWhere((v) => v.id == verse.id);
    if (globalIdx == -1) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerseReaderScreen(
          allVerses: widget.allVerses,
          initialIndex: globalIdx,
          chapterMap: widget.chapterMap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ch = widget.chapter;
    final verses = widget.chapterVerses;
    final useEnglish = widget.lang == 'en';
    final primaryTitle = useEnglish && ch.nameMeaning.isNotEmpty
        ? ch.nameMeaning
        : ch.name;
    final secondaryTitle = useEnglish
        ? ch.nameTransliterated
        : (ch.nameMeaning.isNotEmpty
            ? '${ch.nameTransliterated} · ${ch.nameMeaning}'
            : ch.nameTransliterated);

    return Scaffold(
      backgroundColor: VrajColors.bg,
      appBar: AppBar(
        title: Text(
          'Chapter ${ch.chapterNumber}',
          style: const TextStyle(fontWeight: FontWeight.w700, color: VrajColors.ink),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF145E70), VrajColors.peacock],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: VrajColors.gold.withValues(alpha: 0.7)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1E0E4D5C),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: VrajColors.gold.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: VrajColors.goldSoft.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              'ADHYAYA ${ch.chapterNumber.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: VrajColors.goldSoft,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${verses.length} verses',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: VrajColors.goldSoft.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        primaryTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: VrajColors.surface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        secondaryTitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: VrajColors.peacockSoft.withValues(alpha: 0.95),
                          height: 1.35,
                        ),
                      ),
                      if (ch.summary.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ch.summary,
                                maxLines: _summaryExpanded ? null : 3,
                                overflow: _summaryExpanded ? null : TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: VrajColors.surface.withValues(alpha: 0.92),
                                  height: 1.48,
                                ),
                              ),
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () => setState(() => _summaryExpanded = !_summaryExpanded),
                                child: Text(
                                  _summaryExpanded ? 'Show less' : 'Read full summary',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: VrajColors.goldSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (verses.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(18, 4, 18, 8),
                      child: Text(
                        'JUMP TO VERSE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: VrajColors.muted,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: verses.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final v = verses[i];
                          return ActionChip(
                            label: Text(
                              '${v.verse}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: VrajColors.peacock,
                              ),
                            ),
                            backgroundColor: VrajColors.surface,
                            side: const BorderSide(color: VrajColors.border),
                            shape: const StadiumBorder(),
                            onPressed: () => _openVerse(v),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverList.separated(
                itemCount: verses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final v = verses[i];
                  return _CompactVerseTile(
                    verse: v,
                    onTap: () => _openVerse(v),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactVerseTile extends StatelessWidget {
  const _CompactVerseTile({
    required this.verse,
    required this.onTap,
  });

  final VerseItem verse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VrajColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VrajColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: VrajColors.peacockSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${verse.chapter}.${verse.verse}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: VrajColors.peacock,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      verse.sanskrit,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: VrajColors.ink,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      verse.translation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: VrajColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Icon(Icons.chevron_right_rounded, size: 20, color: VrajColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
