import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../utils/app_languages.dart';

/// Vertical list of every supported language. Languages that are not ready yet
/// are shown disabled with a "coming soon" note.
class LanguageList extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<AppLanguage> onSelected;
  final EdgeInsetsGeometry padding;

  const LanguageList({
    super.key,
    required this.selectedCode,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      shrinkWrap: true,
      padding: padding,
      itemCount: AppLanguages.all.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final lang = AppLanguages.all[i];
        final selected = lang.code == selectedCode;
        final enabled = lang.selectable;
        final primary = theme.colorScheme.primary;
        return Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Material(
            color: selected ? primary.withValues(alpha: 0.12) : theme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: selected ? primary : theme.dividerColor, width: selected ? 2 : 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? () => onSelected(lang) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.nativeName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: enabled ? theme.colorScheme.onSurface : theme.hintColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            enabled ? lang.englishName : '${lang.englishName} · ${'lang_coming_soon'.tr()}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (selected) Icon(Icons.check_circle_rounded, color: primary),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet used from Profile and Home. Applies the choice immediately.
Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * 0.8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('language_label'.tr(), style: Theme.of(sheetContext).textTheme.titleLarge),
                const SizedBox(height: 16),
                Flexible(
                  child: LanguageList(
                    selectedCode: context.locale.languageCode,
                    onSelected: (lang) async {
                      Navigator.of(sheetContext).pop();
                      await context.setLocale(lang.locale);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
