import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/tts_manager.dart';
import '../data/user_data_repository.dart';
import '../data/user_preferences_repository.dart';

/// Réplica de FavoritesViewModel.kt: listas reactivas de favoritos e historial.
class FavoritesViewModel extends ChangeNotifier {
  final UserDataRepository userDataRepository;
  final UserPreferencesRepository prefs;
  final TtsManager ttsManager;

  FavoritesViewModel(
    this.userDataRepository,
    this.prefs,
    this.ttsManager,
  );

  List<FavoriteItem> favorites = const [];
  List<SearchHistoryItem> history = const [];
  StreamSubscription<void>? _changesSub;

  void start() {
    _changesSub = userDataRepository.changes.listen((_) => _reload());
    unawaited(_reload());
  }

  Future<void> _reload() async {
    try {
      favorites = await userDataRepository.observeFavorites();
      history = await userDataRepository.observeHistory();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> removeFavorite(int id) {
    return userDataRepository.removeFavorite(id);
  }

  Future<void> clearHistory() {
    return userDataRepository.clearHistory();
  }

  void speak(String text, String lang) {
    final p = prefs.value;
    ttsManager.englishAccent = p.englishAccent;
    ttsManager.spanishLocaleTag = p.spanishLocaleTag;
    ttsManager.rate = p.ttsRate;
    ttsManager.speak(text, lang);
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    super.dispose();
  }
}
