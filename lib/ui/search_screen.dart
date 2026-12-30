import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/search_view_model.dart';
import 'common_ui.dart';

/// Réplica de SearchScreen.kt: cabecera + campo de búsqueda con pegar/limpiar,
/// chips de dirección, tarjeta de detalle y lista de resultados.
class SearchScreen extends StatefulWidget {
  final SearchViewModel viewModel;
  const SearchScreen({required this.viewModel, super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = widget.viewModel.query;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncController() {
    if (_controller.text != widget.viewModel.query) {
      _controller.text = widget.viewModel.query;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final clip = data?.text ?? '';
    if (clip.trim().isNotEmpty) widget.viewModel.onQueryChange(clip);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final vm = widget.viewModel;
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        _syncController();
        final query = vm.query;
        final selected = vm.selected;
        final showDetail = selected != null && query.trim().isNotEmpty;
        final items = <Widget>[
          if (showDetail)
            _EntryDetailCard(
              entry: selected,
              isFavorite: vm.isFavoriteSelected,
              onToggleFavorite: () => vm.toggleFavorite(selected),
              onSpeak: vm.speak,
              onSpeakSlow: vm.speakSlow,
              onCopy: () {
                Clipboard.setData(
                    ClipboardData(text: '${selected.word} = ${selected.translation}'));
                showNicaToast(context, 'Copiado');
              },
            ),
          if (query.trim().isEmpty)
            _SearchHintCard(label: vm.activePackageLabel)
          else ...[
            for (final entry in vm.results)
              _SearchResultRow(
                entry: entry,
                onClick: () => vm.select(entry),
              ),
            if (vm.results.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Sin resultados en el paquete ${vm.activePackageLabel.toLowerCase()}.',
                  style: TextStyle(color: palette.onSurfaceVariant),
                ),
              ),
          ],
        ];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Diccionario EN ↔ ES',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: NicaBadge(
                      text: 'Paquete ${vm.activePackageLabel}',
                      accent: vm.activePackageLabel == 'Completo',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                onChanged: vm.onQueryChange,
                onSubmitted: (_) => vm.submitSearch(),
                textInputAction: TextInputAction.search,
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: 'Buscar palabra o frase...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Pegar',
                        onPressed: _paste,
                        icon: const Icon(Icons.content_paste_rounded),
                      ),
                      if (query.isNotEmpty)
                        IconButton(
                          tooltip: 'Limpiar',
                          onPressed: () => vm.onQueryChange(''),
                          icon: const Icon(Icons.cleaning_services_rounded),
                        ),
                    ],
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final dir in SearchDirection.values)
                    FilterChip(
                      selected: vm.direction == dir,
                      showCheckmark: false,
                      onSelected: (_) => vm.onDirectionChange(dir),
                      selectedColor: palette.primary.withValues(alpha: 0.18),
                      label: Text(
                        dir.label,
                        style: TextStyle(
                          color: vm.direction == dir ? palette.primary : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: i == items.length - 1 ? 24 : 8),
                        child: items[i],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Tarjeta de ayuda cuando no hay consulta (query en blanco).
class _SearchHintCard extends StatelessWidget {
  final String label;
  const _SearchHintCard({required this.label});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.outline.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: palette.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    size: 18,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Busca sin internet',
                  style: textTheme.titleMedium?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Text(
              'Escribe una palabra en inglés o español. Funciona 100% offline '
              'con el paquete ${label.toLowerCase()}.',
              style: textTheme.bodyMedium?.copyWith(
                color: palette.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  left: BorderSide(color: palette.primary, width: 3),
                ),
              ),
              child: Text(
                'Tip: usa tildes o no, da igual (rápido/rapido).',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de resultado: palabra serif + insignia de idioma, traducción y POS.
class _SearchResultRow extends StatelessWidget {
  final DictionaryEntry entry;
  final VoidCallback onClick;
  const _SearchResultRow({required this.entry, required this.onClick});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.outline.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: onClick,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            entry.word,
                            style: textTheme.titleMedium?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            entry.lang.toUpperCase(),
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.primary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      entry.translation,
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (entry.pos != null && entry.pos!.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    entry.pos!,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


/// Tarjeta académica de detalle de la entrada seleccionada.
class _EntryDetailCard extends StatelessWidget {
  final DictionaryEntry entry;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final void Function(String text, String lang) onSpeak;
  final void Function(String text, String lang) onSpeakSlow;
  final VoidCallback onCopy;

  const _EntryDetailCard({
    required this.entry,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onSpeak,
    required this.onSpeakSlow,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final definitions = entry.definitions.linesClean();
    final synonyms = entry.synonyms.splitTokens();
    final examples = entry.examples.linesClean();
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: palette.primary.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        entry.word,
                        style: textTheme.headlineMedium?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (entry.pos != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: palette.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                entry.pos!.toUpperCase(),
                                style: textTheme.labelSmall?.copyWith(
                                  color: palette.primary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          if (entry.ipa != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: palette.surfaceVariant,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '/${entry.ipa}/',
                                style: textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Favorito',
                  onPressed: onToggleFavorite,
                  icon: Icon(
                    isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 26,
                    color: isFavorite ? palette.primary : palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: palette.surfaceVariant.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10),
                border: Border(
                  left: BorderSide(color: palette.primary, width: 3),
                ),
              ),
              child: Text(
                entry.translation,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
            if (definitions.isNotEmpty) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    'DEFINICIONES (EN)',
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  for (var i = 0; i < definitions.length; i++)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ',
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            definitions[i],
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
            if (synonyms.isNotEmpty) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    'SINÓNIMOS',
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final syn in synonyms)
                        Container(
                          decoration: BoxDecoration(
                            color: palette.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: palette.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          child: Text(
                            syn,
                            style: textTheme.labelMedium?.copyWith(
                              color: palette.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
            if (examples.isNotEmpty) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    'EJEMPLOS',
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  for (final ex in examples)
                    Container(
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: palette.outline.withValues(alpha: 0.7),
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        ex,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const Divider(),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => onSpeak(entry.word, entry.lang),
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: const Text('Audio'),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: () => onSpeakSlow(entry.word, entry.lang),
                  child: const Text('Lento'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.content_copy_rounded, size: 17),
                  label: const Text('Copiar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

extension _TextCleanup on String? {
  /// Equivalente a String?.linesClean(): divide por '\n' y '|', limpia y
  /// quita viñetas '-'/ '•'.
  List<String> linesClean() {
    final self = this;
    if (self == null || self.trim().isEmpty) return const [];
    return self
        .split(RegExp(r'[\n|]'))
        .map((line) => line.trim().replaceFirst(RegExp(r'^[-•]+'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  /// Equivalente a String?.splitTokens(): divide por ',', ';' y '|'.
  List<String> splitTokens() {
    final self = this;
    if (self == null || self.trim().isEmpty) return const [];
    return self
        .split(RegExp(r'[,;|\n]'))
        .map((token) => token.trim())
        .where((token) => token.isNotEmpty)
        .toList();
  }
}

