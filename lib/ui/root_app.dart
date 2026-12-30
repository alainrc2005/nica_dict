import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../viewmodels/app_services.dart';
import 'favorites_screen.dart';
import 'phrases_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'study_screen.dart';

/// Réplica del NavHost de MainActivity.kt: barra superior centrada
/// "NicaDict" + botón de ajustes, barra de navegación inferior con 4
/// pestañas y ajustes en la MISMA Scaffold (la barra inferior sigue visible).
/// El IndexedStack mantiene las 4 pestañas vivas (equivalente a los
/// ViewModel de Koin que sobreviven al NavHost).
class RootApp extends StatefulWidget {
  const RootApp({super.key});

  @override
  State<RootApp> createState() => _RootAppState();
}

class _RootAppState extends State<RootApp> {
  static const List<({String label, IconData icon})> _tabs = [
    (label: 'Buscar', icon: Icons.search_rounded),
    (label: 'Frases', icon: Icons.book_rounded),
    (label: 'Estudio', icon: Icons.school_rounded),
    (label: 'Favoritos', icon: Icons.favorite_rounded),
  ];

  int _tabIndex = 0;
  bool _showSettings = false;

  void _openSettings() {
    if (_showSettings) return; // launchSingleTop = true
    setState(() => _showSettings = true);
  }

  void _selectTab(int index) {
    if (_showSettings) {
      setState(() {
        _showSettings = false;
        _tabIndex = index;
      });
      return;
    }
    if (_tabIndex == index) return; // tocar la pestaña actual = no-op
    setState(() => _tabIndex = index);
  }

  /// Favoritos > Historial: abrir la búsqueda con esa consulta.
  void _openQueryInSearch(String query) {
    setState(() {
      _showSettings = false;
      _tabIndex = 0;
    });
    AppServices.instance.searchViewModel.openQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final services = AppServices.instance;
    return PopScope(
      canPop: !_showSettings,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _showSettings = false);
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: palette.bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: palette.outline.withValues(alpha: 0.35),
            ),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 20,
                color: palette.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'NicaDict',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: palette.primary,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Ajustes',
              onPressed: _openSettings,
              icon: Icon(Icons.settings_rounded, color: palette.onSurfaceVariant),
            ),
          ],
        ),
        body: Stack(
          children: [
            IndexedStack(
              index: _tabIndex,
              children: [
                SearchScreen(viewModel: services.searchViewModel),
                PhrasesScreen(viewModel: services.phrasesViewModel),
                StudyScreen(viewModel: services.studyViewModel),
                FavoritesScreen(
                  viewModel: services.favoritesViewModel,
                  onOpenQuery: _openQueryInSearch,
                ),
              ],
            ),
            if (_showSettings)
              Container(
                color: palette.bg,
                child: SettingsScreen(viewModel: services.settingsViewModel),
              ),
          ],
        ),
        bottomNavigationBar: Builder(
          builder: (context) {
            // Con ajustes abiertos, currentRoute == "settings" no coincide con
            // ninguna pestaña: nada seleccionado (ni indicador) en el original.
            final unselectedStyle = TextStyle(color: palette.onSurfaceVariant);
            final selectedStyle = TextStyle(color: palette.primary);
            return Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: palette.outline.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
              ),
              child: NavigationBar(
                backgroundColor: palette.surface,
                indicatorColor: _showSettings ? palette.surface : palette.primary.withValues(alpha: 0.16),
                selectedIndex: _tabIndex,
                onDestinationSelected: _selectTab,
                labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
                  (states) => _showSettings
                      ? unselectedStyle
                      : (states.contains(WidgetState.selected) ? selectedStyle : unselectedStyle),
                ),
                destinations: [
                  for (var i = 0; i < _tabs.length; i++)
                    NavigationDestination(
                      icon: Icon(
                        _tabs[i].icon,
                        color: i == _tabIndex && !_showSettings
                            ? palette.primary
                            : palette.onSurfaceVariant,
                      ),
                      label: _tabs[i].label,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
