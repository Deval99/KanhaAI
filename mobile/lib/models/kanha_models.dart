class VerseItem {
  const VerseItem({
    required this.id,
    required this.chapter,
    required this.verse,
    required this.sanskrit,
    required this.transliteration,
    required this.translation,
    required this.themes,
    required this.sourceName,
  });

  final String id;
  final int chapter;
  final int verse;
  final String sanskrit;
  final String transliteration;
  final String translation;
  final List<String> themes;
  final String sourceName;

  factory VerseItem.fromJson(Map<String, dynamic> j) => VerseItem(
        id: j['id'] as String,
        chapter: j['chapter'] as int,
        verse: j['verse'] as int,
        sanskrit: j['sanskrit'] as String,
        transliteration: j['transliteration'] as String,
        translation: j['translation'] as String,
        themes: (j['themes'] as List<dynamic>).map((e) => e.toString()).toList(),
        sourceName: (j['source_name'] ?? '') as String,
      );
}

class TopicItem {
  const TopicItem({
    required this.slug,
    required this.title,
    required this.description,
    required this.verseIds,
  });

  final String slug;
  final String title;
  final String description;
  final List<String> verseIds;

  factory TopicItem.fromJson(Map<String, dynamic> j) => TopicItem(
        slug: j['slug'] as String,
        title: j['title'] as String,
        description: j['description'] as String,
        verseIds: (j['verse_ids'] as List<dynamic>).map((e) => e.toString()).toList(),
      );
}

class AskResult {
  const AskResult({
    required this.status,
    required this.advice,
    required this.oneStep,
    required this.verses,
    required this.message,
    required this.helpline,
    required this.creditsRemaining,
    required this.creditsSpent,
    required this.requestId,
  });

  final String status;
  final String advice;
  final String oneStep;
  final List<VerseItem> verses;
  final String message;
  final Map<String, dynamic>? helpline;
  final int creditsRemaining;
  final int creditsSpent;
  final String requestId;

  factory AskResult.fromJson(Map<String, dynamic> j) => AskResult(
        status: j['status'] as String,
        advice: (j['advice'] ?? '') as String,
        oneStep: (j['one_step'] ?? '') as String,
        verses: ((j['verses'] ?? []) as List<dynamic>)
            .map((e) => VerseItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        message: (j['message'] ?? '') as String,
        helpline: j['helpline'] as Map<String, dynamic>?,
        creditsRemaining: (j['credits_remaining'] ?? 0) as int,
        creditsSpent: (j['credits_spent'] ?? 0) as int,
        requestId: (j['request_id'] ?? '') as String,
      );
}

class UserProfile {
  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.age,
  });

  final String firstName;
  final String lastName;
  final int age;
}
