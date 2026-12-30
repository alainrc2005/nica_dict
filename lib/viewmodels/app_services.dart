import '../data/dictionary_database_provider.dart';
import '../data/dictionary_repository.dart';
import '../data/download/download_service.dart';
import '../data/download/manifest_client.dart';
import '../data/phrases_repository.dart';
import '../data/tts_manager.dart';
import '../data/user_data_repository.dart';
import '../data/user_preferences_repository.dart';
import 'favorites_view_model.dart';
import 'phrases_view_model.dart';
import 'search_view_model.dart';
import 'settings_view_model.dart';
import 'study_view_model.dart';

/// Equivalente al módulo Koin de AppModule.kt: grafo de dependencias único
/// mantenido vivo durante toda la app (los ViewModels sobreviven a los
/// cambios de pestaña, igual que los ViewModel de Koin/Android).
class AppServices {
  AppServices._();

  static final AppServices instance = AppServices._();

  late final provider = DictionaryDatabaseProvider();
  late final dictionaryRepository = DictionaryRepository(provider);
  late final userDataRepository = UserDataRepository();
  late final prefsRepository = UserPreferencesRepository();
  late final phrasesRepository = PhrasesRepository();
  late final ttsManager = TtsManager();
  late final manifestClient = ManifestClient();
  late final downloadService = DownloadService(provider, manifestClient);

  late final searchViewModel = SearchViewModel(
    dictionaryRepository,
    userDataRepository,
    prefsRepository,
    ttsManager,
  );
  late final phrasesViewModel = PhrasesViewModel(
    phrasesRepository,
    userDataRepository,
    prefsRepository,
    ttsManager,
  );
  late final studyViewModel = StudyViewModel(
    userDataRepository,
    prefsRepository,
    ttsManager,
    phrasesRepository,
  );
  late final favoritesViewModel = FavoritesViewModel(
    userDataRepository,
    prefsRepository,
    ttsManager,
  );
  late final settingsViewModel = SettingsViewModel(
    prefsRepository,
    provider,
    manifestClient,
    downloadService,
  );

  bool _started = false;

  /// Inicializa preferencias y arranca los suscriptores de los ViewModels.
  /// Idempotente: se puede llamar desde build() sin miedo.
  Future<void> init() async {
    if (_started) return;
    _started = true;
    await prefsRepository.init();
    searchViewModel.start();
    studyViewModel.start();
    favoritesViewModel.start();
    settingsViewModel.start();
  }
}
