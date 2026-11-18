import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../services/station_lookup_service.dart';
import '../services/voice_search_service.dart';
import 'suggestion_list.dart';
import 'voice_mic_button.dart';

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

  /// "12951" / "1 2 9 5 1" -> the number; "Mumbai Rajdhani" -> best matching train's number.
  Future<void> _fromVoice(BuildContext context, String text, TextEditingController controller) async {
    final lang = context.locale.languageCode;
    final digits = VoiceSearchService.digitsOnly(text);
    if (digits.length == 5) {
      controller.text = digits;
      onChanged(digits);
      return;
    }
    final hits = await StationLookupService.instance.searchTrains(text, lang: lang, limit: 1);
    final value = hits.isEmpty ? text : hits.first.number;
    controller.text = value;
    onChanged(value);
  }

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
                if (value.text.isEmpty) {
                  return VoiceMicButton(onText: (t) => _fromVoice(context, t, controller));
                }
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
