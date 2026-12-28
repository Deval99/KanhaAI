import 'package:flutter/material.dart';

import 'models/kanha_models.dart';
import 'screens/advice_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/verses_screen.dart';
import 'services/api_client.dart';
import 'theme/vraj_theme.dart';
import 'ui/atoms/kanha_atoms.dart';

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
  List<TopicItem> _topics = [];
  List<VerseItem> _verses = [];

  Future<void> _loadData() async {
    final results = await Future.wait([
      _api.fetchCredits(),
      _api.fetchDaily(_lang),
      _api.fetchTopics(_lang),
      _api.fetchVerses(_lang),
    ]);
    if (!mounted) return;
    setState(() {
      _credits = results[0] as int;
      _daily = results[1] as VerseItem;
      _topics = results[2] as List<TopicItem>;
      _verses = results[3] as List<VerseItem>;
    });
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
                final updated = await _api.watchMockRewardedAd();
                if (mounted) setState(() => _credits = updated);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ask(String question) async {
    try {
      final res = await _api.ask(question, _lang);
      if (!mounted) return;
      setState(() => _credits = res.creditsRemaining);
      _navKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => AdviceScreen(
            question: question,
            result: res,
            onFeedback: (r) => _api.sendFeedback(res.requestId, r),
          ),
        ),
      );
    } on InsufficientCreditsException {
      await _showRewardSheet();
    }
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
              onComplete: (p, lang) async {
                await _api.saveProfile(p);
                setState(() {
                  _profile = p;
                  _lang = lang;
                });
                await _loadData();
              },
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
                    )
                  : VersesScreen(verses: _verses),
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
