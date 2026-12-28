import 'package:flutter/material.dart';

import '../../theme/vraj_theme.dart';

class WisdomCreditPill extends StatelessWidget {
  const WisdomCreditPill({
    super.key,
    required this.credits,
    required this.onTap,
  });

  final int credits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: VrajColors.goldSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: VrajColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('✦ ', style: TextStyle(color: VrajColors.gold, fontWeight: FontWeight.w700)),
            Text(
              '$credits',
              style: const TextStyle(color: VrajColors.gold, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class TopicPill extends StatelessWidget {
  const TopicPill({
    super.key,
    required this.title,
    required this.onTap,
  });

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: VrajColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VrajColors.border),
        ),
        child: Row(
          children: [
            const Text('✿  ', style: TextStyle(color: VrajColors.gold)),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VrajColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OneStepCallout extends StatelessWidget {
  const OneStepCallout({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VrajColors.goldSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ONE STEP FOR TODAY',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: VrajColors.gold, letterSpacing: 0.6),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 13, color: VrajColors.ink, height: 1.4)),
        ],
      ),
    );
  }
}
