import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'theme/app_theme.dart';
import 'ui/root_app.dart';
import 'viewmodels/app_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NicaDictApp());
}

/// Equivalente al setContent de MainActivity.kt: tema resuelto desde las
/// preferencias y raíz de la app.
class NicaDictApp extends StatelessWidget {
  const NicaDictApp({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppServices.instance;
    // Carga asíncrona de preferencias + arranque de ViewModels (idempotente);
    // hasta que termine se muestran los valores por defecto.
    services.init();
    return ValueListenableBuilder<UserPrefs>(
      valueListenable: services.prefsRepository.notifier,
      builder: (context, prefs, _) {
        return MaterialApp(
          title: 'NicaDict',
          debugShowCheckedModeBanner: false,
          theme: buildNicaTheme(false),
          darkTheme: buildNicaTheme(true),
          themeMode: switch (prefs.themeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          },
          home: NicaDictTheme(
            themeMode: prefs.themeMode,
            child: const RootApp(),
          ),
        );
      },
    );
  }
}
