import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared dropdown-style suggestion list used by [StationField] and
/// [TrainField]'s Autocomplete `optionsViewBuilder`.
class SuggestionList<T extends Object> extends StatelessWidget {
  final Iterable<T> options;
  final void Function(T) onSelected;
  final Widget Function(T) itemBuilder;

  const SuggestionList({super.key, required this.options, required this.onSelected, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    final items = options.toList();
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        color: Theme.of(context).cardColor,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260, minWidth: 260),
          child: items.isEmpty
              ? const SizedBox.shrink()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return InkWell(
                      onTap: () => onSelected(item),
                      child: itemBuilder(item),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class SuggestionRow extends StatelessWidget {
  final String code;
  final String title;
  final IconData icon;

  const SuggestionRow({super.key, required this.code, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
            child: Text(code, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: theme.colorScheme.primary)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: TextStyle(color: muted, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
