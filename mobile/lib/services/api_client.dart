import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/kanha_models.dart';

class InsufficientCreditsException implements Exception {
  InsufficientCreditsException(this.message);
  final String message;
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class KanhaApiClient {
  KanhaApiClient({this.baseUrl = 'http://192.168.1.4:8000/api/v1'});

  // 10.0.2.2 points to host localhost from Android Emulator; override for real devices.
  final String baseUrl;
  String? _deviceToken;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_deviceToken != null) 'X-Device-Token': _deviceToken!,
      };

  String _extractError(http.Response res, String fallback) {
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (detail is List && detail.isNotEmpty) {
          final first = detail.first;
          if (first is Map<String, dynamic> && first['msg'] is String) {
            return first['msg'] as String;
          }
        }
      }
    } catch (_) {}
    return fallback;
  }

  Future<void> _persistToken(String token) async {
    _deviceToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('device_token', token);
  }

  Future<void> initSession() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceToken = prefs.getString('device_token');
    if (_deviceToken != null) return;
    final res = await http.post(Uri.parse('$baseUrl/session/init'));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    await _persistToken(data['device_token'] as String);
  }

  Future<UserProfile?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('device_token');
    if (saved == null || saved.isEmpty) return null;
    _deviceToken = saved;
    final res = await http.get(Uri.parse('$baseUrl/profile'), headers: _headers);
    if (res.statusCode != 200) return null;
    return UserProfile.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<AuthResult> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'email': email.trim(),
        'password': password,
      }),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Could not create account.'));
    }
    final result = AuthResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    await _persistToken(result.deviceToken);
    return result;
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Invalid email or password.'));
    }
    final result = AuthResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    await _persistToken(result.deviceToken);
    return result;
  }

  Future<ForgotPasswordResult> forgotPassword(String email) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/forgot-password'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Could not start password reset.'));
    }
    return ForgotPasswordResult.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<String> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/reset-password'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'reset_token': resetToken.trim(),
        'new_password': newPassword,
      }),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Invalid or expired reset token.'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['message'] ?? 'Password updated.') as String;
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await initSession();
    final res = await http.post(
      Uri.parse('$baseUrl/auth/change-password'),
      headers: _headers,
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Could not update password.'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['message'] ?? 'Password changed.') as String;
  }

  Future<void> logout() async {
    _deviceToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('device_token');
  }

  Future<void> saveProfile(UserProfile profile) async {
    await initSession();
    final res = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: _headers,
      body: jsonEncode({
        'first_name': profile.firstName,
        'last_name': profile.lastName,
        'email': profile.email,
      }),
    );
    if (res.statusCode != 200) {
      throw ApiException(_extractError(res, 'Failed to save profile'));
    }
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

  Future<List<ChapterItem>> fetchChapters(String lang) async {
    final res = await http.get(Uri.parse('$baseUrl/chapters?lang=$lang'));
    if (res.statusCode != 200) return [];
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => ChapterItem.fromJson(e as Map<String, dynamic>)).toList();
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
    if (startRes.statusCode != 200) {
      throw ApiException(_extractError(startRes, 'Daily rewarded ad limit reached. Try again tomorrow.'));
    }
    final sessionId = (jsonDecode(startRes.body) as Map<String, dynamic>)['reward_session_id'];
    if (sessionId is! String || sessionId.isEmpty) {
      throw ApiException('Could not start rewarded ad session.');
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    final doneRes = await http.post(
      Uri.parse('$baseUrl/rewards/dev-mock-complete'),
      headers: _headers,
      body: jsonEncode({'reward_session_id': sessionId}),
    );
    if (doneRes.statusCode != 200) {
      throw ApiException(_extractError(doneRes, 'Could not complete rewarded ad.'));
    }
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
