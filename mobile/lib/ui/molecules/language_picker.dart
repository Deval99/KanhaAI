import 'package:flutter/material.dart';

import '../../theme/vraj_theme.dart';

class AppLanguageOption {
  const AppLanguageOption({
    required this.code,
    required this.shortLabel,
    required this.nativeName,
    required this.englishName,
    required this.glyph,
  });

  final String code;
  final String shortLabel;
  final String nativeName;
  final String englishName;
  final String glyph;
}

const List<AppLanguageOption> kAppLanguages = [
  AppLanguageOption(
    code: 'en',
    shortLabel: 'EN',
    nativeName: 'English',
    englishName: 'Default script',
    glyph: 'A',
  ),
  AppLanguageOption(
    code: 'hi',
    shortLabel: 'हि',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    glyph: 'अ',
  ),
  AppLanguageOption(
    code: 'gu',
    shortLabel: 'ગુ',
    nativeName: 'ગુજરાતી',
    englishName: 'Gujarati',
    glyph: 'અ',
  ),
];

AppLanguageOption appLanguageByCode(String code) {
  return kAppLanguages.firstWhere(
    (item) => item.code == code,
    orElse: () => kAppLanguages.first,
  );
}

Future<String?> showLanguagePickerSheet(
  BuildContext context, {
  required String selectedCode,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: VrajColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LanguagePickerSheet(selectedCode: selectedCode),
  );
}

class LanguagePickerButton extends StatelessWidget {
  const LanguagePickerButton({
    super.key,
    required this.selectedCode,
    required this.onChanged,
    this.compact = false,
  });

  final String selectedCode;
  final ValueChanged<String> onChanged;
  final bool compact;

  Future<void> _openSheet(BuildContext context) async {
    final chosen = await showLanguagePickerSheet(
      context,
      selectedCode: selectedCode,
    );
    if (chosen != null && chosen != selectedCode) {
      onChanged(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = appLanguageByCode(selectedCode);
    return Material(
      color: VrajColors.surface.withValues(alpha: 0.9),
      shape: StadiumBorder(
        side: BorderSide(color: VrajColors.border.withValues(alpha: 0.95)),
      ),
      child: InkWell(
        onTap: () => _openSheet(context),
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11, vertical: compact ? 6 : 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.language_rounded,
                size: 16,
                color: VrajColors.peacock,
              ),
              const SizedBox(width: 5),
              Text(
                compact ? current.shortLabel : current.nativeName,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: VrajColors.ink,
                ),
              ),
              const SizedBox(width: 1),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 17,
                color: VrajColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguagePickerSheet extends StatelessWidget {
  const _LanguagePickerSheet({required this.selectedCode});

  final String selectedCode;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: VrajColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Icon(Icons.translate_rounded, size: 20, color: VrajColors.gold),
                SizedBox(width: 8),
                Text(
                  'Choose your language',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: VrajColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Guidance and verses will be shown in your preferred language.',
              style: TextStyle(fontSize: 13, color: VrajColors.muted),
            ),
            const SizedBox(height: 16),
            for (final option in kAppLanguages) ...[
              _LanguageOptionTile(
                option: option,
                selected: option.code == selectedCode,
                onTap: () => Navigator.pop(context, option.code),
              ),
              if (option != kAppLanguages.last) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AppLanguageOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VrajColors.peacockSoft : VrajColors.bg.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? VrajColors.peacock : VrajColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? VrajColors.peacock : VrajColors.goldSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  option.glyph,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: selected ? VrajColors.surface : VrajColors.gold,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.nativeName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected ? VrajColors.peacock : VrajColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${option.englishName} · ${option.shortLabel}',
                      style: const TextStyle(fontSize: 12, color: VrajColors.muted),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? VrajColors.peacock : Colors.transparent,
                  border: Border.all(
                    color: selected ? VrajColors.peacock : VrajColors.border,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, size: 15, color: VrajColors.surface)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
