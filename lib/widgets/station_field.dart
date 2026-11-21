import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../services/station_lookup_service.dart';
import 'suggestion_list.dart';
import 'voice_mic_button.dart';

/// Station code text field with offline autocomplete by name or code.
/// After selecting a suggestion, shows "NDLS - New Delhi" in the field
/// but passes only the code (e.g. "NDLS") back via [onChanged].
class StationField extends StatefulWidget {
  final String label;
  final String? hint;
  final String? initialValue;
  final ValueChanged<String> onChanged;

  /// Show a mic in the empty field (say "Jaipur"). Off where the card has its own route-level mic.
  final bool voice;

  /// Called right after a spoken station was matched and filled in, so the screen can go straight to
  /// its search (like the train and PNR fields do). Not called when nothing matched.
  final VoidCallback? onVoicePicked;

  const StationField({
    super.key,
    required this.label,
    this.hint,
    this.initialValue,
    required this.onChanged,
    this.voice = true,
    this.onVoicePicked,
  });

  @override
  State<StationField> createState() => _StationFieldState();
}

class _StationFieldState extends State<StationField> {
  /// "Jaipur" -> best matching station, written into the field as "JP - Jaipur".
  Future<void> _fromVoice(String text, TextEditingController controller) async {
    final lang = context.locale.languageCode;
    final hits = await StationLookupService.instance.searchStations(text, lang: lang, limit: 1);
    if (!mounted) return;
    if (hits.isEmpty) {
      controller.text = text; // let them fix it by hand / pick a suggestion
      return;
    }
    controller.text = '${hits.first.code} - ${hits.first.name}';
    widget.onChanged(hits.first.code);
    widget.onVoicePicked?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<StationEntry>(
      initialValue: TextEditingValue(text: widget.initialValue ?? ''),
      optionsBuilder: (TextEditingValue value) async {
        // Strip " - Station Name" part if user typed a selection before
        final query = value.text.contains(' - ')
            ? value.text.split(' - ').first.trim()
            : value.text.trim();
        if (query.isEmpty) return const Iterable<StationEntry>.empty();
        return StationLookupService.instance.searchStations(query, lang: context.locale.languageCode);
      },
      // Show "NDLS - New Delhi" in the text field after selection
      displayStringForOption: (s) => '${s.code} - ${s.name}',
      onSelected: (s) {
        // Only pass the code to the search function
        widget.onChanged(s.code);
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.characters,
          onChanged: (v) {
            // If user typed manually, extract just the code part
            final code = v.contains(' - ')
                ? v.split(' - ').first.trim()
                : v.trim();
            widget.onChanged(code.toUpperCase());
          },
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            prefixIcon: const Icon(Icons.circle_outlined),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isEmpty) {
                  if (!widget.voice) return const SizedBox.shrink();
                  return VoiceMicButton(onText: (t) => _fromVoice(t, controller));
                }
                return IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    widget.onChanged('');
                  },
                );
              },
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return SuggestionList<StationEntry>(
          options: options,
          onSelected: onSelected,
          itemBuilder: (s) => SuggestionRow(
            code: s.code,
            title: s.name,
            icon: Icons.location_on_outlined,
          ),
        );
      },
    );
  }
}
