import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/phrases_view_model.dart';
import 'common_ui.dart';

/// Réplica de PhrasesScreen.kt: chips de categorías en scroll horizontal y
/// tarjetas de frase con audio EN/ES, copiar y guardar en favoritos.
class PhrasesScreen extends StatelessWidget {
  final PhrasesViewModel viewModel;
  const PhrasesScreen({required this.viewModel, super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final vm = viewModel;
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final phrases = vm.phrases;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Frases frecuentes',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                'Listas para call center, entrevistas y vida diaria. Todo offline.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: palette.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final cat in vm.categories)
                      FilterChip(
                        selected: cat == vm.selectedCategory,
                        showCheckmark: false,
                        onSelected: (_) => vm.selectCategory(cat),
                        label: Text(cat.label),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    for (var i = 0; i < phrases.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: i == phrases.length - 1 ? 0 : 8),
                        child: _PhraseCard(
                          phrase: phrases[i],
                          onSpeakEn: () => vm.speak(phrases[i].english, 'en'),
                          onSpeakEs: () => vm.speak(phrases[i].spanish, 'es'),
                          onCopy: () {
                            Clipboard.setData(ClipboardData(
                                text: '${phrases[i].english}\n${phrases[i].spanish}'));
                            showNicaToast(context, 'Copiado');
                          },
                          onFavorite: () {
                            vm.savePhraseAsFavorite(phrases[i]);
                            showNicaToast(context, 'Guardada en favoritos/estudio');
                          },
                        ),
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

/// Tarjeta de frase con tipografía editorial, nota destacada y acciones.
class _PhraseCard extends StatelessWidget {
  final Phrase phrase;
  final VoidCallback onSpeakEn;
  final VoidCallback onSpeakEs;
  final VoidCallback onCopy;
  final VoidCallback onFavorite;

  const _PhraseCard({
    required this.phrase,
    required this.onSpeakEn,
    required this.onSpeakEs,
    required this.onCopy,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.outline.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              phrase.english,
              style: textTheme.titleMedium?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
            Text(
              phrase.spanish,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            if (phrase.note != null && phrase.note!.trim().isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border(
                    left: BorderSide(color: palette.primary, width: 2.5),
                  ),
                ),
                child: Text(
                  phrase.note!,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const Divider(),
            Row(
              spacing: 2,
              children: [
                IconButton(
                  tooltip: 'Audio EN',
                  onPressed: onSpeakEn,
                  icon: Icon(Icons.volume_up_rounded, color: palette.primary),
                ),
                IconButton(
                  tooltip: 'Audio ES',
                  onPressed: onSpeakEs,
                  icon: Icon(Icons.volume_up_rounded, color: palette.success),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Copiar',
                  onPressed: onCopy,
                  icon: const Icon(Icons.content_copy_rounded),
                ),
                IconButton(
                  tooltip: 'Favorito',
                  onPressed: onFavorite,
                  icon: const Icon(Icons.star_border_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
