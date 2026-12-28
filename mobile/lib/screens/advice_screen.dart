import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/organisms/kanha_organisms.dart';
import '../ui/templates/vraj_scaffold.dart';

class AdviceScreen extends StatelessWidget {
  const AdviceScreen({
    super.key,
    required this.question,
    required this.result,
    required this.onFeedback,
  });

  final String question;
  final AskResult result;
  final ValueChanged<int> onFeedback;

  @override
  Widget build(BuildContext context) {
    return VrajScaffold(
      title: 'Kanha AI',
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VrajColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: VrajColors.border),
            ),
            child: Text(question, style: const TextStyle(fontSize: 13, color: VrajColors.ink)),
          ),
          const SizedBox(height: 14),
          if (result.status == 'crisis_support' && result.helpline != null)
            CrisisSupportCard(message: result.message, helpline: result.helpline!)
          else if (result.status == 'policy_refusal')
            PolicyRefusalCard(message: result.message)
          else ...[
            if (result.advice.isNotEmpty)
              KrishnaAdviceCard(
                advice: result.advice,
                oneStep: result.oneStep,
                isCached: result.status == 'cached',
              ),
            if (result.message.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(result.message, style: const TextStyle(fontSize: 13, color: VrajColors.muted)),
            ],
            const SizedBox(height: 12),
            ...result.verses.map(
              (v) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: VerseCard(verse: v, onFeedback: onFeedback),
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
      ),
    );
  }
}
