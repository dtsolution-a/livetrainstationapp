import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../services/station_lookup_service.dart';
import 'suggestion_list.dart';

/// Train number text field with offline autocomplete by train name or
/// number (e.g. typing "rajdhani" suggests "12301 — HOWRAH RAJDHANI").
/// Free text is still accepted — picking a suggestion just fills in its
/// train number.
class TrainField extends StatelessWidget {
  final String label;
  final String? initialValue;
  final ValueChanged<String> onChanged;

  const TrainField({
    super.key,
    required this.label,
    this.initialValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Autocomplete<TrainEntry>(
      initialValue: TextEditingValue(text: initialValue ?? ''),
      optionsBuilder: (TextEditingValue value) async {
        if (value.text.trim().isEmpty) return const Iterable<TrainEntry>.empty();
        return StationLookupService.instance.searchTrains(value.text, lang: context.locale.languageCode);
      },
      displayStringForOption: (t) => t.number,
      onSelected: (t) => onChanged(t.number),
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.train),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                );
              },
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return SuggestionList<TrainEntry>(
          options: options,
          onSelected: onSelected,
          itemBuilder: (t) => SuggestionRow(code: t.number, title: t.name, icon: Icons.train_outlined),
        );
      },
    );
  }
}
