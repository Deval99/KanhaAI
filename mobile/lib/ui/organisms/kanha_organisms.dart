import 'package:flutter/material.dart';

import '../../models/kanha_models.dart';
import '../../theme/vraj_theme.dart';
import '../atoms/kanha_atoms.dart';
import '../molecules/kanha_molecules.dart';

class VerseCard extends StatelessWidget {
  const VerseCard({
    super.key,
    required this.verse,
    this.badgeLabel = 'Verified',
    this.onFeedback,
    this.onTap,
  });

  final VerseItem verse;
  final String badgeLabel;
  final ValueChanged<int>? onFeedback;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              VerseRefChip(reference: 'BG ${verse.chapter}.${verse.verse}'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VerifiedBadge(label: badgeLabel),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: VrajColors.muted),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            verse.sanskrit,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: VrajColors.ink, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            verse.translation,
            style: const TextStyle(fontSize: 13, color: VrajColors.muted, height: 1.5),
          ),
          if (onFeedback != null || onTap != null) ...[
            const SizedBox(height: 12),
            const Divider(color: VrajColors.border, height: 1),
            const SizedBox(height: 6),
            Row(
              children: [
                if (onFeedback != null) ...[
                  IconButton(
                    icon: const Icon(Icons.thumb_up_outlined, size: 18),
                    color: VrajColors.peacock,
                    onPressed: () => onFeedback!(1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.thumb_down_outlined, size: 18),
                    color: VrajColors.muted,
                    onPressed: () => onFeedback!(-1),
                  ),
                ],
                const Spacer(),
                if (onTap != null)
                  const Text(
                    'Read in context',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: VrajColors.peacock,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              child: content,
            )
          : content,
    );
  }
}

class KrishnaAdviceCard extends StatelessWidget {
  const KrishnaAdviceCard({
    super.key,
    required this.advice,
    required this.oneStep,
  });

  final String advice;
  final String oneStep;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: VrajColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VrajColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: VrajColors.gold),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '✦  From Kanha AI',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: VrajColors.peacock),
                      ),
                      const SizedBox(height: 10),
                      Text(advice, style: const TextStyle(fontSize: 14, color: VrajColors.ink, height: 1.55)),
                      if (oneStep.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        OneStepCallout(text: oneStep),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PolicyRefusalCard extends StatelessWidget {
  const PolicyRefusalCard({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.block_outlined, color: VrajColors.muted, size: 18),
                SizedBox(width: 8),
                Text('Policy Notice', style: TextStyle(fontWeight: FontWeight.w700, color: VrajColors.ink)),
              ],
            ),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(fontSize: 13, color: VrajColors.muted, height: 1.5)),
            const SizedBox(height: 8),
            const Text('0 Wisdom Credits spent', style: TextStyle(fontSize: 11, color: VrajColors.tulsi)),
          ],
        ),
      ),
    );
  }
}

class CrisisSupportCard extends StatelessWidget {
  const CrisisSupportCard({super.key, required this.message, required this.helpline});
  final String message;
  final Map<String, dynamic> helpline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VrajColors.lotusSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VrajColors.lotus),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '♥  You are not alone',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: VrajColors.lotus),
          ),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(fontSize: 13, color: VrajColors.ink, height: 1.5)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VrajColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VrajColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${helpline['name'] ?? 'Tele-MANAS'}: ${helpline['phone'] ?? '14416'}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: VrajColors.peacock),
                    ),
                    Text(
                      'Alt: ${helpline['alt_phone'] ?? '1-800-891-4416'}',
                      style: const TextStyle(fontSize: 12, color: VrajColors.muted),
                    ),
                  ],
                ),
                const Icon(Icons.phone_in_talk, color: VrajColors.lotus),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
