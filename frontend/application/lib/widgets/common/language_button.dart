import 'package:flutter/material.dart' hide Text;

import '../../l10n/app_language.dart';
import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Language icon that opens the list of languages.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.color});

  /// Icon colour, by default the one of the bar around it.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tr('Language'),
      color: color,
      icon: const Icon(Icons.translate_rounded),
      onPressed: () => showLanguagePicker(context),
    );
  }
}

/// Bottom sheet with English, Marathi and Hindi. The whole app changes as
/// soon as one is picked.
Future<void> showLanguagePicker(BuildContext context) async {
  final picked = await showModalBottomSheet<AppLanguage>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) {
      final t = Theme.of(context).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Choose language', style: t.titleLarge),
              ),
              for (final language in AppLanguage.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: Text(language.label),
                  selected: language == appLanguage.value,
                  trailing: language == appLanguage.value
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(context, language),
                ),
            ],
          ),
        ),
      );
    },
  );
  if (picked != null) await appLanguage.select(picked);
}
