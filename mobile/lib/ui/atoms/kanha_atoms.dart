import 'package:flutter/material.dart';

import '../../theme/vraj_theme.dart';

class KanhaPrimaryButton extends StatelessWidget {
  const KanhaPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: VrajColors.peacock,
          foregroundColor: VrajColors.surface,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: VrajColors.surface),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.label = 'Verified from DB'});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: VrajColors.tulsiSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '✓ $label',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: VrajColors.tulsi),
      ),
    );
  }
}

class VerseRefChip extends StatelessWidget {
  const VerseRefChip({super.key, required this.reference});
  final String reference;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: VrajColors.peacockSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        reference,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: VrajColors.peacock),
      ),
    );
  }
}

class LotusDivider extends StatelessWidget {
  const LotusDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: VrajColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('✦', style: TextStyle(color: VrajColors.gold, fontSize: 16)),
        ),
        Expanded(child: Divider(color: VrajColors.border)),
      ],
    );
  }
}
