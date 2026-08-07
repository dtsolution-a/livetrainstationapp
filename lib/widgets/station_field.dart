import 'package:flutter/material.dart';

import '../services/station_lookup_service.dart';
import 'suggestion_list.dart';

/// Station code text field with offline autocomplete by name or code
/// (e.g. typing "new delhi" suggests "NDLS — New Delhi"). Free text is
/// still accepted — picking a suggestion just fills in its code.
class StationField extends StatelessWidget {
  final String label;
  final String? hint;
  final String? initialValue;
  final ValueChanged<String> onChanged;

  const StationField({
    super.key,
    required this.label,
    this.hint,
    this.initialValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Autocomplete<StationEntry>(
      initialValue: TextEditingValue(text: initialValue ?? ''),
      optionsBuilder: (TextEditingValue value) async {
        if (value.text.trim().isEmpty) return const Iterable<StationEntry>.empty();
        return StationLookupService.instance.searchStations(value.text);
      },
      displayStringForOption: (s) => s.code,
      onSelected: (s) => onChanged(s.code),
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.characters,
          onChanged: (v) => onChanged(v.toUpperCase()),
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: const Icon(Icons.circle_outlined),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return SuggestionList<StationEntry>(
          options: options,
          onSelected: onSelected,
          itemBuilder: (s) => SuggestionRow(code: s.code, title: s.name, icon: Icons.location_on_outlined),
        );
      },
    );
  }
}
