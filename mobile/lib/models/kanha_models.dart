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

class ChapterItem {
  const ChapterItem({
    required this.chapterNumber,
    required this.name,
    required this.nameTransliterated,
    required this.nameMeaning,
    required this.versesCount,
    required this.summary,
  });

  final int chapterNumber;
  final String name;
  final String nameTransliterated;
  final String nameMeaning;
  final int versesCount;
  final String summary;

  factory ChapterItem.fromJson(Map<String, dynamic> j) => ChapterItem(
        chapterNumber: j['chapter_number'] as int,
        name: (j['name'] ?? '') as String,
        nameTransliterated: (j['name_transliterated'] ?? '') as String,
        nameMeaning: (j['name_meaning'] ?? '') as String,
        versesCount: (j['verses_count'] ?? 0) as int,
        summary: (j['summary'] ?? '') as String,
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
    required this.email,
  });

  final String firstName;
  final String lastName;
  final String email;

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        firstName: (j['first_name'] ?? '') as String,
        lastName: (j['last_name'] ?? '') as String,
        email: (j['email'] ?? '') as String,
      );
}

class AuthResult {
  const AuthResult({
    required this.deviceToken,
    required this.walletId,
    required this.profile,
    required this.balance,
  });

  final String deviceToken;
  final String walletId;
  final UserProfile profile;
  final int balance;

  factory AuthResult.fromJson(Map<String, dynamic> j) => AuthResult(
        deviceToken: j['device_token'] as String,
        walletId: j['wallet_id'] as String,
        profile: UserProfile.fromJson(j),
        balance: (j['balance'] ?? 0) as int,
      );
}

class ForgotPasswordResult {
  const ForgotPasswordResult({
    required this.message,
    this.resetToken,
  });

  final String message;
  final String? resetToken;

  factory ForgotPasswordResult.fromJson(Map<String, dynamic> j) => ForgotPasswordResult(
        message: (j['message'] ?? '') as String,
        resetToken: j['reset_token'] as String?,
      );
}
