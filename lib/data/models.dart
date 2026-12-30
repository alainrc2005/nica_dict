import 'package:flutter/foundation.dart';

/// Diccionario: entrada de búsqueda.
class DictionaryEntry {
  final int id;
  final String lang; // "en" or "es"
  final String word;
  final String wordNorm;
  final String? ipa;
  final String? pos;
  final String translation;
  final String? definitions;
  final String? synonyms;
  final String? examples;

  const DictionaryEntry({
    required this.id,
    required this.lang,
    required this.word,
    required this.wordNorm,
    required this.ipa,
    required this.pos,
    required this.translation,
    this.definitions,
    this.synonyms,
    this.examples,
  });
}

enum SearchDirection {
  auto('Auto'),
  enEs('EN→ES'),
  esEn('ES→EN');

  const SearchDirection(this.label);
  final String label;

  List<String> resolveLangs(bool queryHasSpanishHints) {
    switch (this) {
      case SearchDirection.auto:
        return queryHasSpanishHints ? ['es', 'en'] : ['en', 'es'];
      case SearchDirection.enEs:
        return ['en'];
      case SearchDirection.esEn:
        return ['es'];
    }
  }
}

enum DictionaryPackage {
  core('Básico', 'dictionary_core.db'),
  full('Completo', 'dictionary_full.db');

  const DictionaryPackage(this.label, this.fileName);
  final String label;
  final String fileName;
}

enum AppThemeMode { system, light, dark }

class UserPrefs {
  final String activeDictFile;
  final int activeDictVersion;
  final bool wifiOnly;
  final String englishAccent; // US or UK
  final String spanishLocaleTag;
  final double ttsRate;
  final AppThemeMode themeMode;

  const UserPrefs({
    this.activeDictFile = 'dictionary_core.db',
    this.activeDictVersion = 0,
    this.wifiOnly = true,
    this.englishAccent = 'US',
    this.spanishLocaleTag = 'es-NI',
    this.ttsRate = 1.0,
    this.themeMode = AppThemeMode.system,
  });
}

enum PhraseCategory {
  callCenter('Call Center / Trabajo'),
  interviews('Entrevistas'),
  customerService('Atención al Cliente'),
  travel('Viajes'),
  phrasalVerbs('Phrasal Verbs'),
  daily('Expresiones Cotidianas');

  const PhraseCategory(this.label);
  final String label;
}

class Phrase {
  final String id;
  final PhraseCategory category;
  final String english;
  final String spanish;
  final String? note;

  const Phrase({
    required this.id,
    required this.category,
    required this.english,
    required this.spanish,
    this.note,
  });
}

class SearchHistoryItem {
  final int id;
  final String query;
  final String lang;
  final int timestamp;

  const SearchHistoryItem({
    required this.id,
    required this.query,
    required this.lang,
    required this.timestamp,
  });
}

class FavoriteItem {
  final int id;
  final String word;
  final String lang;
  final String translation;
  final String? ipa;
  final String? pos;
  final String? examples;
  final int createdAt;

  const FavoriteItem({
    required this.id,
    required this.word,
    required this.lang,
    required this.translation,
    this.ipa,
    this.pos,
    this.examples,
    required this.createdAt,
  });
}

class FlashcardProgress {
  final String itemId; // e.g. fav:12 or phrase:travel_1
  final String sourceType; // favorite | phrase
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final int nextReviewAt;

  const FlashcardProgress({
    required this.itemId,
    required this.sourceType,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.nextReviewAt = 0,
  });

  FlashcardProgress copyWith({
    String? itemId,
    String? sourceType,
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    int? nextReviewAt,
  }) {
    return FlashcardProgress(
      itemId: itemId ?? this.itemId,
      sourceType: sourceType ?? this.sourceType,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    );
  }
}

class DownloadManifest {
  final int version;
  final String url;
  final int compressedBytes;
  final int uncompressedBytes;
  final String sha256;

  const DownloadManifest({
    required this.version,
    required this.url,
    required this.compressedBytes,
    required this.uncompressedBytes,
    required this.sha256,
  });
}

enum DownloadStage { idle, downloading, verifying, installing, done }

@immutable
class DownloadUiState {
  final DownloadStage stage;
  final int progress;
  final String message;
  final int? version;

  const DownloadUiState({
    this.stage = DownloadStage.idle,
    this.progress = 0,
    this.message = 'Descargando paquete completo...',
    this.version,
  });

  static const idle = DownloadUiState(stage: DownloadStage.idle);
}
