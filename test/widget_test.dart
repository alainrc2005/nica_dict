import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nica_dict_flutter/data/dictionary_database_provider.dart';
import 'package:nica_dict_flutter/data/dictionary_repository.dart';
import 'package:nica_dict_flutter/data/download/download_service.dart';
import 'package:nica_dict_flutter/data/download/manifest_client.dart';
import 'package:nica_dict_flutter/data/models.dart';
import 'package:nica_dict_flutter/data/phrases_repository.dart';
import 'package:nica_dict_flutter/data/tts_manager.dart';
import 'package:nica_dict_flutter/data/user_data_repository.dart';
import 'package:nica_dict_flutter/data/user_preferences_repository.dart';
import 'package:nica_dict_flutter/theme/app_theme.dart';
import 'package:nica_dict_flutter/ui/common_ui.dart';
import 'package:nica_dict_flutter/ui/favorites_screen.dart';
import 'package:nica_dict_flutter/ui/phrases_screen.dart';
import 'package:nica_dict_flutter/ui/search_screen.dart';
import 'package:nica_dict_flutter/ui/settings_screen.dart';
import 'package:nica_dict_flutter/ui/study_screen.dart';
import 'package:nica_dict_flutter/viewmodels/favorites_view_model.dart';
import 'package:nica_dict_flutter/viewmodels/phrases_view_model.dart';
import 'package:nica_dict_flutter/viewmodels/search_view_model.dart';
import 'package:nica_dict_flutter/viewmodels/settings_view_model.dart';
import 'package:nica_dict_flutter/viewmodels/study_view_model.dart';

void main() {
  testWidgets('NicaDictTheme light proves the Brisa palette', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: NicaDictTheme(
          themeMode: AppThemeMode.light,
          child: const _PaletteProbe(),
        ),
      ),
    );
    expect(find.text('bg-light'), findsOneWidget);
    expect(find.text('primary-light'), findsOneWidget);
    expect(find.text('mode-light'), findsOneWidget);
  });

  testWidgets('system mode follows platform brightness (dark)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(true),
        home: MediaQuery(
          data: const MediaQueryData(platformBrightness: Brightness.dark),
          child: NicaDictTheme(
            themeMode: AppThemeMode.system,
            child: const _PaletteProbe(),
          ),
        ),
      ),
    );
    expect(find.text('bg-dark'), findsOneWidget);
    expect(find.text('mode-dark'), findsOneWidget);
  });

  test('buildNicaTheme maps the original scheme colors', () {
    final dark = buildNicaTheme(true);
    expect(dark.colorScheme.primary, AppColors.nicaPrimary);
    expect(dark.scaffoldBackgroundColor, AppColors.nicaBg);
    expect(dark.cardTheme.elevation, 0);
    expect(dark.cardTheme.margin, EdgeInsets.zero);
    final light = buildNicaTheme(false);
    expect(light.colorScheme.primary, AppColors.lightPrimary);
    expect(light.scaffoldBackgroundColor, AppColors.lightBg);
    expect(light.cardTheme.elevation, 0);
    expect(light.cardTheme.margin, EdgeInsets.zero);
  });

  testWidgets('NicaBadge renders its text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: const Scaffold(
          body: Center(child: NicaBadge(text: 'Paquete Básico')),
        ),
      ),
    );
    expect(find.text('Paquete Básico'), findsOneWidget);
  });

  testWidgets('FavoritesScreen renders populated favorites and history', (tester) async {
    final vm = FavoritesViewModel(
      UserDataRepository(),
      UserPreferencesRepository(),
      TtsManager(),
    );
    vm.favorites = const [
      FavoriteItem(
        id: 1,
        word: 'hello',
        lang: 'en',
        translation: 'hola',
        ipa: 'həˈloʊ',
        pos: 'interj',
        examples: null,
        createdAt: 1000,
      ),
    ];
    vm.history = const [
      SearchHistoryItem(id: 1, query: 'tuani', lang: 'es', timestamp: 1000),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: NicaDictTheme(
          themeMode: AppThemeMode.light,
          child: Scaffold(
            body: FavoritesScreen(viewModel: vm, onOpenQuery: (_) {}),
          ),
        ),
      ),
    );

    expect(find.text('hello'), findsOneWidget);
    expect(find.text('hola'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('tuani'), findsOneWidget);
  });

  testWidgets('StudyScreen flips card to back cleanly', (tester) async {
    final vm = StudyViewModel(
      UserDataRepository(),
      UserPreferencesRepository(),
      TtsManager(),
      PhrasesRepository(),
    );
    vm.selectSource(1); // Call Center phrases (non-empty)

    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(true),
        home: NicaDictTheme(
          themeMode: AppThemeMode.dark,
          child: Scaffold(body: StudyScreen(viewModel: vm)),
        ),
      ),
    );

    expect(find.text('FRONT'), findsOneWidget);
    await tester.tap(find.text('FRONT'));
    await tester.pumpAndSettle();
    expect(find.text('BACK'), findsOneWidget);
  });

  testWidgets('SearchScreen and PhrasesScreen render content', (tester) async {
    final prefs = UserPreferencesRepository();
    final tts = TtsManager();
    final searchVm = SearchViewModel(
      DictionaryRepository(DictionaryDatabaseProvider()),
      UserDataRepository(),
      prefs,
      tts,
    );
    searchVm.query = 'hello';
    const entry = DictionaryEntry(
      id: 1,
      word: 'hello',
      wordNorm: 'hello',
      lang: 'en',
      translation: 'hola',
      pos: 'noun',
      ipa: 'həˈloʊ',
      definitions: 'A greeting',
      synonyms: 'hi, hey',
      examples: 'Hello world!',
    );
    searchVm.results = const [entry];
    searchVm.selected = entry;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: NicaDictTheme(
          themeMode: AppThemeMode.light,
          child: Scaffold(body: SearchScreen(viewModel: searchVm)),
        ),
      ),
    );
    expect(find.text('DEFINICIONES (EN)'), findsOneWidget);
    expect(find.text('SINÓNIMOS'), findsOneWidget);
    expect(find.text('EJEMPLOS'), findsOneWidget);

    final phrasesVm = PhrasesViewModel(
      PhrasesRepository(),
      UserDataRepository(),
      prefs,
      tts,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: NicaDictTheme(
          themeMode: AppThemeMode.light,
          child: Scaffold(body: PhrasesScreen(viewModel: phrasesVm)),
        ),
      ),
    );
    expect(find.text('Frases frecuentes'), findsOneWidget);
  });

  testWidgets('SettingsScreen hides download button when full package is active', (tester) async {
    final provider = DictionaryDatabaseProvider();
    final manifestClient = ManifestClient();
    final vm = SettingsViewModel(
      UserPreferencesRepository(),
      provider,
      manifestClient,
      DownloadService(provider, manifestClient),
    );
    vm.activeFileName = DictionaryPackage.full.fileName;
    vm.activeVersion = 1;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildNicaTheme(false),
        home: NicaDictTheme(
          themeMode: AppThemeMode.light,
          child: Scaffold(body: SettingsScreen(viewModel: vm)),
        ),
      ),
    );

    expect(find.text('Completo'), findsOneWidget);
    expect(find.text('Volver a básico'), findsOneWidget);
    expect(find.text('Consultar paquete completo'), findsNothing);
    expect(find.text('Descargar paquete completo'), findsNothing);
  });
}

class _PaletteProbe extends StatelessWidget {
  const _PaletteProbe();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      children: [
        Text(palette.bg == AppColors.lightBg ? 'bg-light' : 'bg-dark'),
        Text(palette.primary == AppColors.lightPrimary ? 'primary-light' : 'primary-dark'),
        Text(palette.isDark ? 'mode-dark' : 'mode-light'),
      ],
    );
  }
}