import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../ui/organisms/kanha_organisms.dart';
import '../ui/templates/vraj_scaffold.dart';

class VersesScreen extends StatelessWidget {
  const VersesScreen({super.key, required this.verses});
  final List<VerseItem> verses;

  @override
  Widget build(BuildContext context) {
    return VrajScaffold(
      title: 'Gita Verses',
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: verses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => VerseCard(verse: verses[i], badgeLabel: 'Canonical'),
      ),
    );
  }
}
