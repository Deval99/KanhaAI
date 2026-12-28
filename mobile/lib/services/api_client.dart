import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/kanha_models.dart';

class InsufficientCreditsException implements Exception {
  InsufficientCreditsException(this.message);
  final String message;
}

class KanhaApiClient {
  KanhaApiClient({this.baseUrl = 'http://10.0.2.2:8000/api/v1'});

  // 10.0.2.2 points to host localhost from Android Emulator; override for real devices.
  final String baseUrl;
  String? _deviceToken;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_deviceToken != null) 'X-Device-Token': _deviceToken!,
      };

  Future<void> initSession() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceToken = prefs.getString('device_token');
    if (_deviceToken != null) return;
    final res = await http.post(Uri.parse('$baseUrl/session/init'));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    _deviceToken = data['device_token'] as String;
    await prefs.setString('device_token', _deviceToken!);
  }

  Future<void> saveProfile(UserProfile profile) async {
    await initSession();
    final res = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: _headers,
      body: jsonEncode({
        'first_name': profile.firstName,
        'last_name': profile.lastName,
        'age': profile.age,
      }),
    );
    if (res.statusCode != 200) throw Exception('Failed to save profile');
  }

  Future<int> fetchCredits() async {
    await initSession();
    final res = await http.get(Uri.parse('$baseUrl/wallet'), headers: _headers);
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['balance'] ?? 0) as int;
  }

  Future<VerseItem> fetchDaily(String lang) async {
    final res = await http.get(Uri.parse('$baseUrl/daily?lang=$lang'));
    return VerseItem.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<TopicItem>> fetchTopics(String lang) async {
    final res = await http.get(Uri.parse('$baseUrl/topics?lang=$lang'));
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => TopicItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<VerseItem>> fetchVerses(String lang) async {
    final res = await http.get(Uri.parse('$baseUrl/verses?lang=$lang'));
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => VerseItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AskResult> ask(String question, String lang) async {
    await initSession();
    final res = await http.post(
      Uri.parse('$baseUrl/ask'),
      headers: _headers,
      body: jsonEncode({'question': question, 'lang': lang, 'mode': 'standard'}),
    );
    if (res.statusCode == 402) {
      throw InsufficientCreditsException(
        "You've used today's free Wisdom Credits. Watch a short ad to continue.",
      );
    }
    if (res.statusCode != 200) throw Exception('Request failed (${res.statusCode})');
    return AskResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<int> watchMockRewardedAd() async {
    await initSession();
    final startRes = await http.post(Uri.parse('$baseUrl/rewards/start'), headers: _headers);
    final sessionId = (jsonDecode(startRes.body) as Map<String, dynamic>)['reward_session_id'];
    await Future<void>.delayed(const Duration(seconds: 2));
    final doneRes = await http.post(
      Uri.parse('$baseUrl/rewards/dev-mock-complete'),
      headers: _headers,
      body: jsonEncode({'reward_session_id': sessionId}),
    );
    final done = jsonDecode(doneRes.body) as Map<String, dynamic>;
    return (done['balance'] ?? 0) as int;
  }

  Future<void> sendFeedback(String requestId, int rating) async {
    await http.post(
      Uri.parse('$baseUrl/feedback'),
      headers: _headers,
      body: jsonEncode({'request_id': requestId, 'rating': rating}),
    );
  }
}
