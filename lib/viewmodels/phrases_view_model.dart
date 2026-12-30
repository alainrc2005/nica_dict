import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/phrases_repository.dart';
import '../data/tts_manager.dart';
import '../data/user_data_repository.dart';
import '../data/user_preferences_repository.dart';

/// Réplica de PhrasesViewModel.kt.
class PhrasesViewModel extends ChangeNotifier {
  final PhrasesRepository phrasesRepository;
  final UserDataRepository userDataRepository;
  final UserPreferencesRepository prefs;
  final TtsManager ttsManager;

  PhrasesViewModel(
    this.phrasesRepository,
    this.userDataRepository,
    this.prefs,
    this.ttsManager,
  );

  PhraseCategory selectedCategory = PhraseCategory.callCenter;

  List<PhraseCategory> get categories => PhraseCategory.values;

  List<Phrase> get phrases => phrasesRepository.byCategory(selectedCategory);

  void selectCategory(PhraseCategory category) {
    selectedCategory = category;
    notifyListeners();
  }

  void speak(String text, String lang, {bool slow = false}) {
    final p = prefs.value;
    ttsManager.englishAccent = p.englishAccent;
    ttsManager.spanishLocaleTag = p.spanishLocaleTag;
    ttsManager.rate = slow ? 0.65 : p.ttsRate;
    ttsManager.speak(text, lang);
  }

  Future<void> savePhraseAsFavorite(Phrase phrase) {
    return userDataRepository.toggleFavorite(
      word: phrase.english,
      lang: 'en',
      translation: phrase.spanish,
      ipa: null,
      pos: 'phrase',
      examples: phrase.note,
    );
  }
}
