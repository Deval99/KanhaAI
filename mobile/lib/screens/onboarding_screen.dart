import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/atoms/kanha_atoms.dart';
import '../ui/templates/vraj_scaffold.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.initialLang,
    required this.onComplete,
  });

  final String initialLang;
  final Future<void> Function(UserProfile profile, String lang) onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _age = TextEditingController();
  late String _lang = widget.initialLang;
  bool _saving = false;

  Future<void> _submit() async {
    final parsedAge = int.tryParse(_age.text.trim()) ?? 22;
    if (_first.text.trim().isEmpty || _last.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.onComplete(
        UserProfile(firstName: _first.text.trim(), lastName: _last.text.trim(), age: parsedAge.clamp(1, 120)),
        _lang,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return VrajScaffold(
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 28),
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: VrajColors.peacock,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VrajColors.gold, width: 2),
              ),
              child: const Center(
                child: Text('✦', style: TextStyle(fontSize: 34, color: VrajColors.goldSoft)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kanha AI',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: VrajColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'YOUR GITA COMPANION',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: VrajColors.gold),
          ),
          const SizedBox(height: 20),
          const LotusDivider(),
          const SizedBox(height: 16),
          const Text(
            'Calm, practical mental well-being guidance rooted in the Bhagavad Gita. No astrology—just timeless clarity.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: VrajColors.muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'en', label: Text('EN')),
              ButtonSegment(value: 'hi', label: Text('हि')),
              ButtonSegment(value: 'gu', label: Text('ગુ')),
            ],
            selected: {_lang},
            onSelectionChanged: (s) => setState(() => _lang = s.first),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: TextField(controller: _first, decoration: const InputDecoration(labelText: 'First name'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _last, decoration: const InputDecoration(labelText: 'Last name'))),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Age'),
          ),
          const SizedBox(height: 22),
          KanhaPrimaryButton(label: 'Begin with Kanha AI', isLoading: _saving, onPressed: _submit),
          const SizedBox(height: 10),
          const Text(
            'No email required. Your name stays private and is never sent to AI.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: VrajColors.muted),
          ),
        ],
      ),
    );
  }
}
