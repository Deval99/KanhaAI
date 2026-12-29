import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/templates/vraj_scaffold.dart';
import 'chapter_detail_screen.dart';
import 'verse_reader_screen.dart';

class VersesScreen extends StatefulWidget {
  const VersesScreen({
    super.key,
    required this.verses,
    this.chapters = const [],
    this.lang = 'en',
  });

  final List<VerseItem> verses;
  final List<ChapterItem> chapters;
  final String lang;

  @override
  State<VersesScreen> createState() => _VersesScreenState();
}

class _VersesScreenState extends State<VersesScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ChapterItem> get _resolvedChapters {
    if (widget.chapters.isNotEmpty) return widget.chapters;
    final counts = <int, int>{};
    for (final v in widget.verses) {
      counts[v.chapter] = (counts[v.chapter] ?? 0) + 1;
    }
    final numbers = counts.keys.toList()..sort();
    return [
      for (final num in numbers)
        ChapterItem(
          chapterNumber: num,
          name: 'अध्याय $num',
          nameTransliterated: 'Chapter $num',
          nameMeaning: '',
          versesCount: counts[num]!,
          summary: '',
        ),
    ];
  }

  Map<int, ChapterItem> get _chapterMap => {
        for (final ch in _resolvedChapters) ch.chapterNumber: ch,
      };

  List<VerseItem> _versesForChapter(int chapterNumber) {
    return widget.verses.where((v) => v.chapter == chapterNumber).toList();
  }

  List<VerseItem> _searchVerses(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final normalizedRef = q.replaceFirst(RegExp(r'^(bg|ch|chapter)\s*'), '');
    final matches = <VerseItem>[];
    for (final v in widget.verses) {
      final ref = '${v.chapter}.${v.verse}';
      if (ref == normalizedRef || ref.startsWith(normalizedRef)) {
        matches.add(v);
        continue;
      }
      if (v.translation.toLowerCase().contains(q) ||
          v.transliteration.toLowerCase().contains(q) ||
          v.sanskrit.contains(q) ||
          v.themes.any((t) => t.toLowerCase().contains(q))) {
        matches.add(v);
      }
    }
    return matches;
  }

  void _openChapter(ChapterItem chapter) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChapterDetailScreen(
          chapter: chapter,
          chapterVerses: _versesForChapter(chapter.chapterNumber),
          allVerses: widget.verses,
          chapterMap: _chapterMap,
          lang: widget.lang,
        ),
      ),
    );
  }

  void _openVerse(VerseItem verse) {
    final idx = widget.verses.indexWhere((v) => v.id == verse.id);
    if (idx == -1) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerseReaderScreen(
          allVerses: widget.verses,
          initialIndex: idx,
          chapterMap: _chapterMap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapters = _resolvedChapters;
    final isSearching = _query.trim().isNotEmpty;
    final searchResults = isSearching ? _searchVerses(_query) : const <VerseItem>[];

    return VrajScaffold(
      title: 'Explore the Gita',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: VrajColors.goldSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: VrajColors.border),
                ),
                child: Text(
                  '${chapters.length} Chapters · ${widget.verses.length} Verses',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: VrajColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search verse (e.g. 2.47) or keyword...',
              hintStyle: const TextStyle(fontSize: 13.5, color: VrajColors.muted),
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: VrajColors.peacock),
              suffixIcon: isSearching
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: 18, color: VrajColors.muted),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: isSearching
                ? _buildSearchResults(searchResults)
                : _buildChaptersList(chapters),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(List<VerseItem> results) {
    if (results.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 36, color: VrajColors.border),
            SizedBox(height: 8),
            Text(
              'No verses matched your search.',
              style: TextStyle(fontSize: 13.5, color: VrajColors.muted),
            ),
          ],
        ),
      );
    }

    final displayCount = results.length > 50 ? 50 : results.length;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: displayCount + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == 0) {
          return Text(
            results.length > 50
                ? 'Showing first 50 of ${results.length} matches'
                : '${results.length} match${results.length == 1 ? '' : 'es'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: VrajColors.muted,
            ),
          );
        }
        final v = results[i - 1];
        return _SearchVerseCard(verse: v, onTap: () => _openVerse(v));
      },
    );
  }

  Widget _buildChaptersList(List<ChapterItem> chapters) {
    if (chapters.isEmpty) {
      return const Center(
        child: Text(
          'Loading chapters...',
          style: TextStyle(fontSize: 13.5, color: VrajColors.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: chapters.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final ch = chapters[i];
        return _ChapterCard(
          chapter: ch,
          lang: widget.lang,
          onTap: () => _openChapter(ch),
        );
      },
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.lang,
    required this.onTap,
  });

  final ChapterItem chapter;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final useEnglish = lang == 'en';
    final primaryTitle = useEnglish && chapter.nameMeaning.isNotEmpty
        ? chapter.nameMeaning
        : chapter.name;
    final secondaryTitle = useEnglish
        ? chapter.nameTransliterated
        : (chapter.nameMeaning.isNotEmpty
            ? '${chapter.nameTransliterated} · ${chapter.nameMeaning}'
            : chapter.nameTransliterated);
    return Material(
      color: VrajColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VrajColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF15677A), VrajColors.peacock],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: VrajColors.gold.withValues(alpha: 0.8), width: 1.2),
                ),
                child: Text(
                  chapter.chapterNumber.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: VrajColors.goldSoft,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            primaryTitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: VrajColors.ink,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: VrajColors.peacockSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${chapter.versesCount} v.',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: VrajColors.peacock,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      secondaryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: VrajColors.gold,
                      ),
                    ),
                    if (chapter.summary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        chapter.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.2,
                          color: VrajColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Icon(Icons.chevron_right_rounded, size: 20, color: VrajColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchVerseCard extends StatelessWidget {
  const _SearchVerseCard({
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: VrajColors.peacockSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'BG ${verse.chapter}.${verse.verse}',
                  style: const TextStyle(
                    fontSize: 11.5,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: VrajColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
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
              const Icon(Icons.chevron_right_rounded, size: 20, color: VrajColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
