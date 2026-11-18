import 'package:flutter/material.dart';

import '../services/voice_search_service.dart';
import 'voice_mic_button.dart';

class PremiumTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final int? maxLength;
  final bool obscureText;
  final String? Function(String?)? validator;

  /// Show a mic in the empty field that fills in the spoken digits (PNR, train number...).
  final bool voiceDigits;

  const PremiumTextField({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.prefixIcon,
    this.keyboardType,
    this.maxLength,
    this.obscureText = false,
    this.validator,
    this.voiceDigits = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLength: maxLength,
      obscureText: obscureText,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: theme.colorScheme.primary) : null,
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            if (value.text.isEmpty) {
              if (!voiceDigits) return const SizedBox.shrink();
              return VoiceMicButton(onText: (t) {
                final d = VoiceSearchService.digitsOnly(t);
                controller.text = maxLength != null && d.length > maxLength! ? d.substring(0, maxLength!) : d;
              });
            }
            return IconButton(
              icon: const Icon(Icons.clear_rounded, size: 20),
              onPressed: () => controller.clear(),
            );
          },
        ),
        filled: true,
        fillColor: theme.cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: theme.dividerColor, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: theme.dividerColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }
}
