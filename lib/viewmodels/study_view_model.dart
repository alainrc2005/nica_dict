import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/phrases_repository.dart';
import '../data/tts_manager.dart';
import '../data/user_data_repository.dart';
import '../data/user_preferences_repository.dart';

/// Tarjeta de estudio (réplica de StudyCard.kt).
class StudyCard {
  final String itemId;
  final String sourceType; // favorite | phrase
  final String front;
  final String frontLang;
  final String back;
  final String backLang;
  final String? example;

  const StudyCard({
    required this.itemId,
    required this.sourceType,
    required this.front,
    required this.frontLang,
    required this.back,
    required this.backLang,
    this.example,
  });
}

/// Réplica de StudyViewModel.kt: fuentes de Favoritos o categorías de frases,
/// navegación, volteo y calificación SM-2.
class StudyViewModel extends ChangeNotifier {
  final UserDataRepository userRepo;
  final UserPreferencesRepository prefs;
  final TtsManager ttsManager;
  final PhrasesRepository phrasesRepository;

  StudyViewModel(
    this.userRepo,
    this.prefs,
    this.ttsManager,
    this.phrasesRepository,
  );

  static final List<String> categoryLabels =
      ['Favoritos', ...PhraseCategory.values.map((c) => c.label)];

  int selectedSourceIndex = 0;
  int index = 0;
  bool showBack = false;
  List<FavoriteItem> favorites = const [];
  List<FlashcardProgress> progress = const [];
  StreamSubscription<void>? _changesSub;

  void start() {
    _changesSub = userRepo.changes.listen((_) => _reload());
    unawaited(_reload());
  }

  Future<void> _reload() async {
    try {
      favorites = await userRepo.observeFavorites();
      progress = await userRepo.observeProgress();
    } catch (_) {}
    notifyListeners();
  }

  List<StudyCard> get cards => _buildCards(selectedSourceIndex, favorites);

  StudyCard? get current {
    final c = cards;
    return (index >= 0 && index < c.length) ? c[index] : null;
  }

  int get dueCount {
    final now = DateTime.now().millisecondsSinceEpoch;
    return cards.where((c) {
      final matches = progress.where((p) => p.itemId == c.itemId);
      if (matches.isEmpty) return true;
      return matches.first.nextReviewAt <= now;
    }).length;
  }

  List<StudyCard> _buildCards(int sourceIndex, List<FavoriteItem> favs) {
    if (sourceIndex == 0) {
      return favs
          .map((f) => StudyCard(
                itemId: 'fav:${f.id}',
                sourceType: 'favorite',
                front: f.word,
                frontLang: f.lang,
                back: f.translation,
                backLang: f.lang == 'en' ? 'es' : 'en',
                example: f.examples,
              ))
          .toList();
    }
    final catIndex = sourceIndex - 1;
    final category = catIndex >= 0 && catIndex < PhraseCategory.values.length
        ? PhraseCategory.values[catIndex]
        : PhraseCategory.callCenter;
    return phrasesRepository.byCategory(category)
        .map((p) => StudyCard(
              itemId: 'phrase:${p.id}',
              sourceType: 'phrase',
              front: p.english,
              frontLang: 'en',
              back: p.spanish,
              backLang: 'es',
              example: p.note,
            ))
        .toList();
  }

  void selectSource(int value) {
    selectedSourceIndex = value;
    index = 0;
    showBack = false;
    notifyListeners();
  }

  void flip() {
    showBack = !showBack;
    notifyListeners();
  }

  void next() {
    final count = cards.length;
    if (count == 0) return;
    index = (index + 1) % count;
    showBack = false;
    notifyListeners();
  }

  void prev() {
    final count = cards.length;
    if (count == 0) return;
    index = index - 1 < 0 ? count - 1 : index - 1;
    showBack = false;
    notifyListeners();
  }

  Future<void> grade(int quality) async {
    final card = current;
    if (card == null) return;
    await userRepo.recordReview(card.itemId, card.sourceType, quality);
    next();
  }

  void speak(String text, String lang, {bool slow = false}) {
    final p = prefs.value;
    ttsManager.englishAccent = p.englishAccent;
    ttsManager.spanishLocaleTag = p.spanishLocaleTag;
    ttsManager.rate = slow ? 0.65 : p.ttsRate;
    ttsManager.speak(text, lang);
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    super.dispose();
  }
}
