import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/favorites_view_model.dart';
import 'common_ui.dart';

/// Réplica de FavoritesScreen.kt: pestañas Favoritos/Historial con tarjetas
/// de acción (audio, copiar, eliminar) y filas de historial que reabren la
/// búsqueda al tocarlas.
class FavoritesScreen extends StatefulWidget {
  final FavoritesViewModel viewModel;
  final void Function(String query) onOpenQuery;
  const FavoritesScreen({
    required this.viewModel,
    required this.onOpenQuery,
    super.key,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final favorites = vm.favorites;
        final history = vm.history;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Favoritos e historial',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Favoritos'),
                  Tab(text: 'Historial'),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, _) {
                    return _tabController.index == 0
                        ? _FavoritesTab(
                            favorites: favorites,
                            onSpeak: (fav) =>
                                vm.speak(fav.word, fav.lang),
                            onCopy: (fav) async {
                              await Clipboard.setData(ClipboardData(
                                text: '${fav.word} = ${fav.translation}',
                              ));
                              if (context.mounted) {
                                showNicaToast(context, 'Copiado');
                              }
                            },
                            onRemove: (fav) => vm.removeFavorite(fav.id),
                          )
                        : _HistoryTab(
                            history: history,
                            onClear: vm.clearHistory,
                            onOpen: widget.onOpenQuery,
                          );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Contenido de la pestaña Favoritos.
class _FavoritesTab extends StatelessWidget {
  final List<FavoriteItem> favorites;
  final void Function(FavoriteItem fav) onSpeak;
  final Future<void> Function(FavoriteItem fav) onCopy;
  final void Function(FavoriteItem fav) onRemove;
  const _FavoritesTab({
    required this.favorites,
    required this.onSpeak,
    required this.onCopy,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    if (favorites.isEmpty) {
      return const _EmptyState(
        title: 'No tienes favoritos todavía.',
        subtitle: 'Guarda palabras desde Buscar o Frases.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemCount: favorites.length,
      itemBuilder: (context, i) {
        final fav = favorites[i];
        return Card(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: palette.outline.withValues(alpha: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        fav.word,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        fav.translation,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: palette.onSurfaceVariant),
                      ),
                      if ((fav.ipa ?? '').isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '/${fav.ipa}/',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                  color: palette.primary,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Audio',
                  onPressed: () => onSpeak(fav),
                  icon: const Icon(Icons.volume_up_rounded),
                ),
                IconButton(
                  tooltip: 'Copiar',
                  onPressed: () => onCopy(fav),
                  icon: const Icon(Icons.content_copy_rounded),
                ),
                IconButton(
                  tooltip: 'Eliminar',
                  onPressed: () => onRemove(fav),
                  icon: const Icon(Icons.delete_rounded),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Contenido de la pestaña Historial con botón de limpiar y filas que
/// reabren la búsqueda al tocarlas.
class _HistoryTab extends StatelessWidget {
  final List<SearchHistoryItem> history;
  final VoidCallback onClear;
  final void Function(String query) onOpen;
  const _HistoryTab({
    required this.history,
    required this.onClear,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: history.isEmpty ? null : onClear,
              child: const Text('Limpiar historial'),
            ),
          ],
        ),
        if (history.isEmpty)
          const _EmptyState(
            title: 'Sin historial.',
            subtitle: 'Tus búsquedas recientes aparecerán aquí.',
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 24),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemCount: history.length,
              itemBuilder: (context, i) {
                final h = history[i];
                return Card(
                  color: palette.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                        color: palette.outline.withValues(alpha: 0.5)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onOpen(h.query),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: palette.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  h.query,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        fontFamily: 'serif',
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                Text(
                                  h.lang.toUpperCase(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: palette.primary,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: palette.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Estado vacío reutilizable (tarjeta surface 16dp).
class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  const _EmptyState({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              subtitle,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

