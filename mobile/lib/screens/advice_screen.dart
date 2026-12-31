import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../services/api_client.dart';
import '../theme/vraj_theme.dart';
import '../ui/atoms/kanha_atoms.dart';
import '../ui/molecules/diya_loader.dart';
import '../ui/organisms/kanha_organisms.dart';
import '../ui/templates/vraj_scaffold.dart';
import 'verse_reader_screen.dart';

class AdviceScreen extends StatefulWidget {
  const AdviceScreen({
    super.key,
    required this.question,
    this.result,
    this.loadResult,
    this.onResultLoaded,
    this.onInsufficientCredits,
    required this.onFeedback,
    this.allVerses = const [],
    this.chapterMap = const {},
  });

  final String question;
  final AskResult? result;
  final Future<AskResult> Function()? loadResult;
  final ValueChanged<AskResult>? onResultLoaded;
  final VoidCallback? onInsufficientCredits;
  final void Function(String requestId, int rating) onFeedback;
  final List<VerseItem> allVerses;
  final Map<int, ChapterItem> chapterMap;

  @override
  State<AdviceScreen> createState() => _AdviceScreenState();
}

class _AdviceScreenState extends State<AdviceScreen> {
  AskResult? _result;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _result = widget.result;
    if (_result == null && widget.loadResult != null) {
      _fetch();
    }
  }

  Future<void> _fetch() async {
    final loader = widget.loadResult;
    if (loader == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await loader();
      if (!mounted) return;
      widget.onResultLoaded?.call(res);
      setState(() {
        _result = res;
        _loading = false;
      });
    } on InsufficientCreditsException {
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onInsufficientCredits?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _openVerse(VerseItem verse) {
    final currentResult = _result;
    final source = widget.allVerses.isNotEmpty
        ? widget.allVerses
        : (currentResult?.verses ?? const <VerseItem>[]);
    final idx = source.indexWhere((v) => v.id == verse.id);
    if (idx == -1) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerseReaderScreen(
          allVerses: source,
          initialIndex: idx,
          chapterMap: widget.chapterMap,
        ),
      ),
    );
  }

  Widget _buildBodyContent() {
    if (_loading || (_result == null && _error == null)) {
      return const DiyaLoadingView(key: ValueKey('loading'));
    }

    if (_error != null) {
      return Container(
        key: const ValueKey('error'),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: VrajColors.lotusSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VrajColors.lotus.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 19, color: VrajColors.lotus),
                SizedBox(width: 8),
                Text(
                  'Could not reach Kanha AI',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: VrajColors.lotus),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(fontSize: 13, color: VrajColors.ink, height: 1.45),
            ),
            if (widget.loadResult != null) ...[
              const SizedBox(height: 14),
              KanhaPrimaryButton(label: 'Try Again', onPressed: _fetch),
            ],
          ],
        ),
      );
    }

    final result = _result!;
    return Column(
      key: ValueKey('result_${result.requestId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.status == 'crisis_support' && result.helpline != null)
          CrisisSupportCard(message: result.message, helpline: result.helpline!)
        else if (result.status == 'policy_refusal')
          PolicyRefusalCard(message: result.message)
        else ...[
          if (result.advice.isNotEmpty)
            KrishnaAdviceCard(
              advice: result.advice,
              oneStep: result.oneStep,
            ),
          if (result.message.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(result.message, style: const TextStyle(fontSize: 13, color: VrajColors.muted)),
          ],
          const SizedBox(height: 12),
          ...result.verses.map(
            (v) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: VerseCard(
                verse: v,
                onFeedback: (rating) => widget.onFeedback(result.requestId, rating),
                onTap: () => _openVerse(v),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'AI-assisted Gita reflection · Not medical or therapy advice',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: VrajColors.muted),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return VrajScaffold(
      title: 'Kanha AI',
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VrajColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: VrajColors.border),
            ),
            child: Text(widget.question, style: const TextStyle(fontSize: 13, color: VrajColors.ink)),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: _buildBodyContent(),
          ),
        ],
      ),
    );
  }
}
