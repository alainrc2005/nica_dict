import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/dictionary_repository.dart';
import '../data/models.dart';
import '../data/tts_manager.dart';
import '../data/user_data_repository.dart';
import '../data/user_preferences_repository.dart';

/// Réplica de SearchViewModel.kt: búsqueda con debounce de 150 ms, selección,
/// historial automático (debounce 900 ms) y TTS con acento/locale de prefs.
class SearchViewModel extends ChangeNotifier {
  final DictionaryRepository dictionaryRepository;
  final UserDataRepository userDataRepository;
  final UserPreferencesRepository prefs;
  final TtsManager ttsManager;

  SearchViewModel(
    this.dictionaryRepository,
    this.userDataRepository,
    this.prefs,
    this.ttsManager,
  );

  String query = '';
  SearchDirection direction = SearchDirection.auto;
  List<DictionaryEntry> results = const [];
  DictionaryEntry? selected;
  bool isFavoriteSelected = false;
  String activePackageLabel = DictionaryPackage.core.label;
  String activeFileName = DictionaryPackage.core.fileName;

  Timer? _searchDebounce;
  Timer? _autoHistoryTimer;
  int _searchToken = 0;
  String? _lastAutoLogged;
  StreamSubscription<void>? _userDataSub;
  void Function()? _prefsListener;

  void start() {
    _syncFromPrefs();
    _prefsListener = () {
      _syncFromPrefs();
      notifyListeners();
    };
    prefs.notifier.addListener(_prefsListener!);
    _userDataSub = userDataRepository.changes.listen((_) => _refreshFavoriteState());
  }

  void _syncFromPrefs() {
    final p = prefs.value;
    if (p.activeDictFile != activeFileName) {
      activeFileName = p.activeDictFile;
      activePackageLabel =
          p.activeDictFile == DictionaryPackage.full.fileName
              ? DictionaryPackage.full.label
              : DictionaryPackage.core.label;
      // El original incluye prefs en el combine de resultsFlow: al cambiar el
      // paquete activo se relanza la búsqueda.
      unawaited(_runSearch());
    }
  }

  void onQueryChange(String value) {
    query = value;
    selected = null;
    notifyListeners();
    _scheduleSearch();
    _scheduleAutoHistory();
  }

  void onDirectionChange(SearchDirection value) {
    direction = value;
    notifyListeners();
    unawaited(_runSearch());
    _scheduleAutoHistory();
  }

  /// Abre una consulta externa (p. ej. desde el historial de Favoritos).
  void openQuery(String value) {
    query = value;
    selected = null;
    notifyListeners();
    unawaited(_runSearch());
    _scheduleAutoHistory();
  }

  void select(DictionaryEntry entry) {
    selected = entry;
    notifyListeners();
    _refreshFavoriteState();
    unawaited(userDataRepository.addHistory(entry.word, entry.lang));
    _scheduleAutoHistory();
  }

  void submitSearch() {
    final entry = selected ?? (results.isNotEmpty ? results.first : null);
    if (entry == null) return;
    select(entry);
  }

  void clearSelection() {
    selected = null;
    notifyListeners();
    _refreshFavoriteState();
  }

  Future<void> toggleFavorite(DictionaryEntry entry) async {
    await userDataRepository.addHistory(entry.word, entry.lang);
    await userDataRepository.toggleFavorite(
      word: entry.word,
      lang: entry.lang,
      translation: entry.translation,
      ipa: entry.ipa,
      pos: entry.pos,
      examples: entry.examples,
    );
    // El stream `changes` refresca isFavoriteSelected.
  }

  void speak(String text, String lang) {
    final p = prefs.value;
    ttsManager.englishAccent = p.englishAccent;
    ttsManager.spanishLocaleTag = p.spanishLocaleTag;
    ttsManager.rate = p.ttsRate;
    ttsManager.speak(text, lang);
  }

  void speakSlow(String text, String lang) {
    final p = prefs.value;
    final old = ttsManager.rate;
    ttsManager.englishAccent = p.englishAccent;
    ttsManager.spanishLocaleTag = p.spanishLocaleTag;
    ttsManager.rate = 0.65;
    ttsManager.speak(text, lang);
    ttsManager.rate = old;
  }

  void _scheduleSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      unawaited(_runSearch());
    });
  }

  Future<void> _runSearch() async {
    final token = ++_searchToken;
    final q = query;
    final dir = direction;
    final file = activeFileName;
    try {
      final res = await dictionaryRepository.search(q, dir, file);
      if (token != _searchToken) return;
      results = res;
      selected = selected ?? (res.isNotEmpty ? res.first : null);
      notifyListeners();
      _refreshFavoriteState();
    } catch (_) {
      if (token != _searchToken) return;
      results = const [];
      notifyListeners();
    }
  }

  Future<void> _refreshFavoriteState() async {
    final sel = selected;
    if (sel == null) {
      if (isFavoriteSelected) {
        isFavoriteSelected = false;
        notifyListeners();
      }
      return;
    }
    try {
      final fav = await userDataRepository.isFavorite(sel.word, sel.lang);
      if (selected == sel && fav != isFavoriteSelected) {
        isFavoriteSelected = fav;
        notifyListeners();
      }
    } catch (_) {}
  }

  void _scheduleAutoHistory() {
    _autoHistoryTimer?.cancel();
    _autoHistoryTimer = Timer(const Duration(milliseconds: 900), _autoLog);
  }

  void _autoLog() {
    final q = query.trim();
    final entry = selected;
    if (entry == null) return;
    if (q.length < 2) return;
    final key = '${entry.lang}|${entry.word.toLowerCase()}|$q';
    if (key == _lastAutoLogged) return;
    _lastAutoLogged = key;
    unawaited(userDataRepository.addHistory(entry.word, entry.lang));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _autoHistoryTimer?.cancel();
    if (_prefsListener != null) prefs.notifier.removeListener(_prefsListener!);
    _userDataSub?.cancel();
    super.dispose();
  }
}
