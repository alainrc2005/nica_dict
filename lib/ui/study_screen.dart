import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../viewmodels/app_services.dart';
import '../viewmodels/study_view_model.dart';

/// Réplica de StudyScreen.kt: selector de fuente, flashcard con volteo 3D,
/// navegación y calificación SM-2.
class StudyScreen extends StatelessWidget {
  final StudyViewModel viewModel;
  const StudyScreen({required this.viewModel, super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final vm = viewModel;
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        final card = vm.current;
        final cards = vm.cards;
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                'Modo estudio',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                'Flashcards offline con repetición simple. '
                'Pendientes ahora: ${vm.dueCount}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: palette.onSurfaceVariant),
              ),
              DropdownButtonFormField<int>(
                key: ValueKey(vm.selectedSourceIndex),
                initialValue: vm.selectedSourceIndex,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Fuente',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (var i = 0; i < StudyViewModel.categoryLabels.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(StudyViewModel.categoryLabels[i]),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) vm.selectSource(value);
                },
              ),
              if (card == null)
                Card(
                  color: palette.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(
                          'No hay tarjetas en esta fuente.',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Agrega favoritos o elige una categoría de frases.',
                          style: TextStyle(color: palette.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Expanded(
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: vm.showBack ? 180 : 0),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      builder: (context, angle, _) {
                        return GestureDetector(
                          onTap: vm.flip,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateY(angle * math.pi / 180),
                            child: Card(
                              color: palette.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                                side: BorderSide(
                                  color: palette.outline.withValues(alpha: 0.65),
                                  width: 1.2,
                                ),
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                height: 320,
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Center(
                                    child: angle <= 90
                                        ? _FlashcardFront(card: card)
                                        : _FlashcardBack(card: card),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Anterior',
                      onPressed: vm.prev,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      '${vm.index + 1} / ${cards.length}',
                      style: TextStyle(color: palette.onSurfaceVariant),
                    ),
                    IconButton(
                      tooltip: 'Siguiente',
                      onPressed: vm.next,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => vm.grade(1),
                        child: const Text('Otra vez'),
                      ),
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => vm.grade(4),
                        child: const Text('Bien'),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => vm.grade(5),
                        child: const Text('Fácil'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Cara frontal de la flashcard (se muestra cuando la rotación <= 90°).
class _FlashcardFront extends StatelessWidget {
  final StudyCard card;
  const _FlashcardFront({required this.card});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final vm = AppServices.instance.studyViewModel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 10,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: palette.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'FRONT',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
        ),
        Text(
          card.front,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          'Toca para ver la traducción',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: palette.onSurfaceVariant),
        ),
        IconButton(
          tooltip: 'Audio',
          onPressed: () => vm.speak(card.front, card.frontLang),
          icon: Icon(Icons.volume_up_rounded, color: palette.primary),
        ),
      ],
    );
  }
}

/// Cara trasera de la flashcard, pre-rotada 180° para el volteo.
class _FlashcardBack extends StatelessWidget {
  final StudyCard card;
  const _FlashcardBack({required this.card});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final vm = AppServices.instance.studyViewModel;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()..rotateY(math.pi),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 10,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'BACK',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.success,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
            ),
          ),
          Text(
            card.back,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w600,
                ),
          ),
          if (card.example != null)
            Text(
              card.example!,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
          IconButton(
            tooltip: 'Audio',
            onPressed: () => vm.speak(card.back, card.backLang),
            icon: Icon(Icons.volume_up_rounded, color: palette.success),
          ),
        ],
      ),
    );
  }
}

