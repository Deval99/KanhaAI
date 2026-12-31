import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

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

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _speech = stt.SpeechToText();
  late final AnimationController _pulseController;

  bool _speechReady = false;
  bool _listening = false;
  String _prefixBeforeSpeech = '';
  List<stt.LocaleName> _locales = const [];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.72,
      upperBound: 1.0,
    );
  }

  @override
  void dispose() {
    _speech.cancel();
    _pulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: VrajColors.peacock,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String? _resolveLocaleId() {
    final targetPrefix = switch (widget.lang) {
      'hi' => 'hi',
      'gu' => 'gu',
      _ => 'en',
    };
    final exactIndian = _locales.where((l) {
      final id = l.localeId.toLowerCase().replaceAll('-', '_');
      return id == '${targetPrefix}_in';
    });
    if (exactIndian.isNotEmpty) return exactIndian.first.localeId;

    final anyMatch = _locales.where(
      (l) => l.localeId.toLowerCase().startsWith(targetPrefix),
    );
    if (anyMatch.isNotEmpty) return anyMatch.first.localeId;
    return null;
  }

  void _stopListeningUi() {
    _pulseController.stop();
    _pulseController.value = 1.0;
    if (mounted && _listening) {
      setState(() => _listening = false);
    }
  }

  Future<void> _toggleListening() async {
    FocusScope.of(context).unfocus();

    if (_listening) {
      await _speech.stop();
      _stopListeningUi();
      return;
    }

    if (!_speechReady) {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _stopListeningUi();
          }
        },
        onError: (error) {
          _stopListeningUi();
          if (error.permanent) {
            _showMessage('Voice input stopped: ${error.errorMsg}');
          }
        },
      );
      if (!available) {
        _showMessage('Voice input is unavailable. Check microphone permissions.');
        return;
      }
      _speechReady = true;
      _locales = await _speech.locales();
    }

    final existing = _controller.text.trim();
    _prefixBeforeSpeech = existing.isEmpty ? '' : '$existing ';

    setState(() => _listening = true);
    _pulseController.repeat(reverse: true);

    await _speech.listen(
      localeId: _resolveLocaleId(),
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        final spoken = result.recognizedWords.trim();
        final combined = '$_prefixBeforeSpeech$spoken';
        final clipped = combined.length > 500 ? combined.substring(0, 500) : combined;
        _controller.value = TextEditingValue(
          text: clipped,
          selection: TextSelection.collapsed(offset: clipped.length),
        );
        if (result.finalResult) {
          _stopListeningUi();
        }
      },
    );
  }

  Future<void> _submitForm() async {
    if (_listening) {
      await _speech.stop();
      _stopListeningUi();
    }
    final text = _controller.text.trim();
    if (text.length < 2) return;
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    await widget.onAsk(text);
  }

  Future<void> _submitTopic(TopicItem topic) async {
    if (_listening) {
      await _speech.stop();
      _stopListeningUi();
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    await widget.onAsk('Guide me on ${topic.title}');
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
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'What is weighing on your mind?',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VrajColors.muted),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _VoiceInputButton(
                        listening: _listening,
                        pulse: _pulseController,
                        onTap: _toggleListening,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _controller,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: _listening
                          ? 'Listening... speak calmly.'
                          : 'Share your situation calmly or tap the mic...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  KanhaPrimaryButton(
                    label: 'Seek Guidance  ·  1 ✦',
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
                onTap: () => _submitTopic(t),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VoiceInputButton extends StatelessWidget {
  const _VoiceInputButton({
    required this.listening,
    required this.pulse,
    required this.onTap,
  });

  final bool listening;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: listening ? pulse : const AlwaysStoppedAnimation<double>(1.0),
      child: Material(
        color: listening ? VrajColors.lotusSoft : VrajColors.peacockSoft,
        shape: StadiumBorder(
          side: BorderSide(
            color: listening ? VrajColors.lotus : VrajColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  listening ? Icons.stop_rounded : Icons.mic_none_rounded,
                  size: 16,
                  color: listening ? VrajColors.lotus : VrajColors.peacock,
                ),
                const SizedBox(width: 4),
                Text(
                  listening ? 'Stop' : 'Speak',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: listening ? VrajColors.lotus : VrajColors.peacock,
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
