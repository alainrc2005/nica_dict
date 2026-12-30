import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

/// Réplica de TtsManager.kt: cola de enunciados pendientes hasta que el motor
/// está listo, locale resuelto por acento/locale tag, QUEUE_FLUSH.
class TtsManager {
  final FlutterTts _tts = FlutterTts();

  bool _ready = false;
  bool _initializing = false;
  final List<_Utterance> _pending = [];

  String englishAccent = 'US'; // US | UK
  String spanishLocaleTag = 'es-NI';
  double rate = 1.0;

  Future<void> _ensureInit() async {
    if (_ready || _initializing) return;
    _initializing = true;
    try {
      // 0 = QUEUE_FLUSH (igual que TextToSpeech.QUEUE_FLUSH).
      await _tts.setQueueMode(0);
      _ready = true;
      _flushPending();
    } catch (_) {
      // El plugin reintenta en la próxima llamada.
    } finally {
      _initializing = false;
    }
  }

  void speak(String text, String lang) {
    if (text.trim().isEmpty) return;
    // La tasa se captura al momento de llamar (igual que el original): así
    // speakSlow(0.65) no corre con la tasa restaurada.
    final utterance = _Utterance(text, lang, rate);
    if (!_ready) {
      _pending.add(utterance);
      _ensureInit();
      return;
    }
    _speakNow(utterance);
  }

  void _flushPending() {
    while (_pending.isNotEmpty) {
      final next = _pending.removeAt(0);
      _speakNow(next);
    }
  }

  Future<void> _speakNow(_Utterance u) async {
    final locale = resolveLocale(u.lang);
    try {
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(u.rate);
      await _tts.speak(u.text);
    } catch (_) {
      // Silencioso: igual que el log.w del original.
    }
  }

  String resolveLocale(String lang) {
    switch (lang.toLowerCase()) {
      case 'en':
        return englishAccent == 'UK' ? 'en-GB' : 'en-US';
      case 'es':
        return spanishLocaleTag;
      default:
        return Platform.localeName.replaceFirst('_', '-');
    }
  }

  Future<bool> isLanguageAvailable(String lang) async {
    if (!_ready) return false;
    try {
      final res = await _tts.isLanguageAvailable(resolveLocale(lang));
      // Android devuelve un Int (>= LANG_AVAILABLE = 2); otras plataformas Bool.
      if (res is bool) return res;
      if (res is int) return res >= 2;
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    _pending.clear();
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

class _Utterance {
  final String text;
  final String lang;
  final double rate;

  const _Utterance(this.text, this.lang, this.rate);
}