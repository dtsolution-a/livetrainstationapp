import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'voice_search_sheet.dart';

/// Small mic for the end of a text field: listens, then hands the recognised text to [onText].
class VoiceMicButton extends StatelessWidget {
  final ValueChanged<String> onText;
  const VoiceMicButton({super.key, required this.onText});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'voice_title'.tr(),
      icon: Icon(Icons.mic_rounded, color: Theme.of(context).colorScheme.primary),
      onPressed: () async {
        final text = await VoiceSearchSheet.showText(context);
        if (text != null && text.isNotEmpty) onText(text);
      },
    );
  }
}
