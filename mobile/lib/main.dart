import 'package:flutter/material.dart';

import 'models/kanha_models.dart';
import 'screens/advice_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/verses_screen.dart';
import 'services/api_client.dart';
import 'theme/vraj_theme.dart';
import 'ui/atoms/kanha_atoms.dart';
import 'ui/organisms/account_sheet.dart';

void main() => runApp(const KanhaApp());

class KanhaApp extends StatefulWidget {
  const KanhaApp({super.key});

  @override
  State<KanhaApp> createState() => _KanhaAppState();
}

class _KanhaAppState extends State<KanhaApp> {
  final _api = KanhaApiClient();
  final _navKey = GlobalKey<NavigatorState>();
  UserProfile? _profile;
  String _lang = 'en';
  int _credits = 2;
  int _tab = 0;
  VerseItem? _daily;
  List<ChapterItem> _chapters = [];
  List<TopicItem> _topics = [];
  List<VerseItem> _verses = [];

  @override
  void initState() {
    super.initState();
    _restoreIfSignedIn();
  }

  Future<void> _restoreIfSignedIn() async {
    try {
      final restored = await _api.restoreSession();
      if (!mounted || restored == null || restored.email.isEmpty) return;
      setState(() => _profile = restored);
      await _loadData();
    } catch (_) {}
  }

  Future<void> _loadData() async {
    final results = await Future.wait([
      _api.fetchCredits(),
      _api.fetchDaily(_lang),
      _api.fetchChapters(_lang),
      _api.fetchTopics(_lang),
      _api.fetchVerses(_lang),
    ]);
    if (!mounted) return;
    setState(() {
      _credits = results[0] as int;
      _daily = results[1] as VerseItem;
      _chapters = results[2] as List<ChapterItem>;
      _topics = results[3] as List<TopicItem>;
      _verses = results[4] as List<VerseItem>;
    });
  }

  Future<void> _applyAuth(AuthResult result, String lang) async {
    setState(() {
      _profile = result.profile;
      _credits = result.balance;
      _lang = lang;
      _tab = 0;
    });
    await _loadData();
  }

  void _showAccountSheet() {
    final ctx = _navKey.currentContext;
    final profile = _profile;
    if (ctx == null || profile == null) return;
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: VrajColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AccountSheet(
        profile: profile,
        currentLang: _lang,
        onSaveProfile: (firstName, lastName) async {
          final updated = UserProfile(
            firstName: firstName,
            lastName: lastName,
            email: profile.email,
          );
          await _api.saveProfile(updated);
          if (!mounted) return;
          setState(() => _profile = updated);
        },
        onLangChange: (l) async {
          setState(() => _lang = l);
          await _loadData();
        },
        onChangePassword: (curr, next) => _api.changePassword(currentPassword: curr, newPassword: next),
        onLogout: () async {
          await _api.logout();
          if (!mounted) return;
          setState(() {
            _profile = null;
            _tab = 0;
          });
        },
      ),
    );
  }

  Future<void> _showRewardSheet() async {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    await showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: VrajColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('✦', style: TextStyle(fontSize: 32, color: VrajColors.gold)),
            const SizedBox(height: 8),
            const Text('Unlock Wisdom Credits', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Watch one short ad to earn extra Wisdom Credits, or browse all verses for free until 12:00 AM IST.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: VrajColors.muted),
            ),
            const SizedBox(height: 18),
            KanhaPrimaryButton(
              label: 'Watch short ad (Mock SSV)',
              onPressed: () async {
                Navigator.pop(sheetCtx);
                try {
                  final updated = await _api.watchMockRewardedAd();
                  if (mounted) setState(() => _credits = updated);
                } catch (e) {
                  final msgCtx = _navKey.currentContext;
                  if (msgCtx != null && msgCtx.mounted) {
                    ScaffoldMessenger.of(msgCtx).showSnackBar(
                      SnackBar(
                        content: Text(e.toString()),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: VrajColors.lotus,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ask(String question) async {
    if (_credits <= 0) {
      await _showRewardSheet();
      return;
    }
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => AdviceScreen(
          question: question,
          loadResult: () => _api.ask(question, _lang),
          onResultLoaded: (res) {
            if (mounted) setState(() => _credits = res.creditsRemaining);
          },
          onInsufficientCredits: () {
            _showRewardSheet();
          },
          onFeedback: (reqId, r) => _api.sendFeedback(reqId, r),
          allVerses: _verses,
          chapterMap: {for (final ch in _chapters) ch.chapterNumber: ch},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kanha AI: Your Gita Companion',
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      theme: buildVrajTheme(),
      home: _profile == null
          ? OnboardingScreen(
              initialLang: _lang,
              onRegister: (first, last, email, password, lang) async {
                final res = await _api.register(
                  firstName: first,
                  lastName: last,
                  email: email,
                  password: password,
                );
                await _applyAuth(res, lang);
              },
              onLogin: (email, password, lang) async {
                final res = await _api.login(email: email, password: password);
                await _applyAuth(res, lang);
              },
              onForgotPassword: (email) => _api.forgotPassword(email),
              onResetPassword: (email, token, newPassword) => _api.resetPassword(
                email: email,
                resetToken: token,
                newPassword: newPassword,
              ),
            )
          : Scaffold(
              body: _tab == 0
                  ? HomeScreen(
                      firstName: _profile!.firstName,
                      credits: _credits,
                      lang: _lang,
                      dailyVerse: _daily,
                      topics: _topics,
                      onAsk: _ask,
                      onLangChange: (l) async {
                        setState(() => _lang = l);
                        await _loadData();
                      },
                      onWatchAd: _showRewardSheet,
                      onOpenAccount: _showAccountSheet,
                    )
                  : VersesScreen(
                      chapters: _chapters,
                      verses: _verses,
                      lang: _lang,
                    ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                backgroundColor: VrajColors.surface,
                indicatorColor: VrajColors.peacockSoft,
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Verses'),
                ],
              ),
            ),
    );
  }
}
