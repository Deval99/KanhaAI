import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/atoms/kanha_atoms.dart';
import '../ui/molecules/kanha_molecules.dart';
import '../ui/organisms/kanha_organisms.dart';
import '../ui/templates/vraj_scaffold.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.firstName,
    required this.credits,
    required this.lang,
    required this.dailyVerse,
    required this.topics,
    required this.onAsk,
    required this.onLangChange,
    required this.onWatchAd,
    this.onOpenAccount,
  });

  final String firstName;
  final int credits;
  final String lang;
  final VerseItem? dailyVerse;
  final List<TopicItem> topics;
  final Future<void> Function(String question) onAsk;
  final ValueChanged<String> onLangChange;
  final Future<void> Function() onWatchAd;
  final VoidCallback? onOpenAccount;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  bool _loadingForm = false;
  String? _loadingTopicSlug;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    final text = _controller.text.trim();
    if (text.length < 2 || _loadingForm || _loadingTopicSlug != null) return;
    setState(() => _loadingForm = true);
    try {
      await widget.onAsk(text);
    } finally {
      if (mounted) setState(() => _loadingForm = false);
    }
  }

  Future<void> _submitTopic(TopicItem topic) async {
    if (_loadingForm || _loadingTopicSlug != null) return;
    setState(() => _loadingTopicSlug = topic.slug);
    try {
      await widget.onAsk('Guide me on ${topic.title}');
    } finally {
      if (mounted) setState(() => _loadingTopicSlug = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return VrajScaffold(
      title: 'Namaste, ${widget.firstName}',
      actions: [
        if (widget.onOpenAccount != null)
          IconButton(
            icon: const Icon(Icons.person_outline, color: VrajColors.peacock),
            tooltip: 'Profile Settings',
            onPressed: widget.onOpenAccount,
          ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: WisdomCreditPill(credits: widget.credits, onTap: widget.onWatchAd),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        children: [
          if (widget.dailyVerse != null) ...[
            const Text('Verse of the Day', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: VrajColors.gold)),
            const SizedBox(height: 6),
            VerseCard(verse: widget.dailyVerse!, badgeLabel: 'Daily'),
            const SizedBox(height: 16),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What is weighing on your mind?',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VrajColors.muted),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _controller,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(hintText: 'Share your situation calmly...'),
                  ),
                  const SizedBox(height: 8),
                  KanhaPrimaryButton(
                    label: 'Seek Guidance  ·  1 ✦',
                    isLoading: _loadingForm,
                    onPressed: _submitForm,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Everyday Well-Being', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: VrajColors.ink)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.topics.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 3.1,
            ),
            itemBuilder: (_, i) {
              final t = widget.topics[i];
              return TopicPill(
                title: t.title,
                isLoading: _loadingTopicSlug == t.slug,
                onTap: () => _submitTopic(t),
              );
            },
          ),
        ],
      ),
    );
  }
}
