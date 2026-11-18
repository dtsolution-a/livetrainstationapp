import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/voice_search_service.dart';

enum _Phase { starting, listening, processing, retry, unavailable }

/// Bottom sheet: listens, sends the text to the server and pops with the understood [VoiceRoute].
class VoiceSearchSheet extends StatefulWidget {
  /// Text-only mode just returns what was heard (for a single field); no server round trip.
  final bool textOnly;
  const VoiceSearchSheet({super.key, this.textOnly = false});

  /// Fill one field by voice: returns the recognised text, or null if cancelled.
  static Future<String?> showText(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const VoiceSearchSheet(textOnly: true),
    );
  }

  static Future<VoiceRoute?> show(BuildContext context) {
    return showModalBottomSheet<VoiceRoute>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const VoiceSearchSheet(),
    );
  }

  @override
  State<VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

class _VoiceSearchSheetState extends State<VoiceSearchSheet> with SingleTickerProviderStateMixin {
  final SpeechToText _stt = SpeechToText();
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  _Phase _phase = _Phase.starting;
  String _heard = '';
  String _message = '';
  bool _handled = false;
  Timer? _silenceTimer; // fires when the speaker has stopped, even if the recogniser never says "final"
  Timer? _hardLimit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _hardLimit?.cancel();
    _pulse.dispose();
    _stt.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.starting;
      _heard = '';
      _message = '';
      _handled = false;
    });
    final lang = context.locale.languageCode;

    final ready = await _stt.initialize(onStatus: _onStatus, onError: _onError);
    if (!mounted) return;
    if (!ready) {
      setState(() => _phase = _Phase.unavailable);
      return;
    }
    final localeId = VoiceSearchService.pickLocale(await _stt.locales(), lang);
    if (!mounted) return;
    // Mark "listening" BEFORE starting: status events can arrive before listen() returns.
    _pulse.repeat(reverse: true);
    setState(() => _phase = _Phase.listening);
    _hardLimit?.cancel();
    _hardLimit = Timer(const Duration(seconds: 30), () {
      if (_handled || !mounted) return;
      _heard.trim().isNotEmpty ? _process() : _fail('voice_no_speech'.tr());
    });
    await _stt.listen(
      onResult: _onResult,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.search,
        localeId: localeId,
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  void _onResult(SpeechRecognitionResult r) {
    if (!mounted || _handled) return;
    setState(() => _heard = r.recognizedWords);
    if (_heard.trim().isEmpty) return;
    if (r.finalResult) {
      _process();
      return;
    }
    // Partial text keeps arriving while they talk; ~1.6 s with nothing new = they are done.
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!_handled && mounted) _process();
    });
  }

  void _onStatus(String status) {
    if (!mounted || _handled) return;
    if (status == 'done' || status == 'notListening') {
      if (_heard.trim().isNotEmpty) {
        _process();
      } else {
        _fail('voice_no_speech'.tr());
      }
    }
  }

  void _onError(SpeechRecognitionError e) {
    if (!mounted || _handled) return;
    if (e.errorMsg.contains('permission')) {
      setState(() => _phase = _Phase.unavailable);
    } else {
      _fail('voice_no_speech'.tr());
    }
  }

  void _fail(String message) {
    _handled = true;
    _silenceTimer?.cancel();
    _hardLimit?.cancel();
    _pulse.stop();
    _stt.cancel();
    setState(() {
      _phase = _Phase.retry;
      _message = message;
    });
  }

  Future<void> _process() async {
    if (_handled) return;
    _handled = true;
    _silenceTimer?.cancel();
    _hardLimit?.cancel();
    _pulse.stop();
    _stt.stop(); // release the mic while the server thinks
    if (widget.textOnly) {
      Navigator.of(context).pop(_heard.trim());
      return;
    }
    setState(() => _phase = _Phase.processing);
    final result = await VoiceSearchService.parse(_heard, context.locale.languageCode);
    if (!mounted) return;
    if (result.route != null) {
      Navigator.of(context).pop(result.route);
    } else {
      setState(() {
        _phase = _Phase.retry;
        _message = result.networkError ? 'voice_network'.tr() : (result.retryMessage ?? 'voice_no_speech'.tr());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listening = _phase == _Phase.listening;
    final busy = _phase == _Phase.starting || _phase == _Phase.processing;

    final title = switch (_phase) {
      _Phase.starting => 'voice_title'.tr(),
      _Phase.listening => 'voice_listening'.tr(),
      _Phase.processing => 'voice_processing'.tr(),
      _Phase.retry => 'voice_title'.tr(),
      _Phase.unavailable => 'voice_title'.tr(),
    };

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: (_phase == _Phase.retry) ? _start : null,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, child) {
                  final scale = listening ? 1 + _pulse.value * 0.18 : 1.0;
                  return Container(
                    width: 96 * scale,
                    height: 96 * scale,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(alpha: listening ? 0.18 : 0.10),
                    ),
                    child: child,
                  );
                },
                child: Center(
                  child: busy
                      ? SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3, color: theme.colorScheme.primary))
                      : Icon(
                          _phase == _Phase.unavailable ? Icons.mic_off_rounded : Icons.mic_rounded,
                          size: 44,
                          color: theme.colorScheme.primary,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_heard.isNotEmpty && _phase != _Phase.unavailable)
              Text('“$_heard”', textAlign: TextAlign.center, style: theme.textTheme.titleMedium)
            else if (!widget.textOnly && (_phase == _Phase.listening || _phase == _Phase.starting))
              Text('voice_hint'.tr(), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
            if (_phase == _Phase.retry) ...[
              const SizedBox(height: 12),
              Text(_message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: _start, icon: const Icon(Icons.mic_rounded), label: Text('voice_again'.tr())),
            ],
            if (_phase == _Phase.unavailable) ...[
              Text('voice_unavailable'.tr(), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              FilledButton(onPressed: openAppSettings, child: Text('voice_settings'.tr())),
            ],
          ],
        ),
      ),
    );
  }
}
