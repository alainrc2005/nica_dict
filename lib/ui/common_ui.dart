import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Chip pequeño académico, opcionalmente con icono y en color de acento.
class NicaBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool accent;

  const NicaBadge({required this.text, this.icon, this.accent = false, super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final container =
        accent ? palette.primary.withValues(alpha: 0.14) : palette.surfaceVariant;
    final content = accent ? palette.primary : palette.onSurfaceVariant;
    final borderColor = accent
        ? palette.primary.withValues(alpha: 0.35)
        : palette.outline.withValues(alpha: 0.65);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: content),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: content,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
          ),
        ],
      ),
    );
  }
}

/// Réplica de SectionTitle (Compose): fila con título + subtítulo opcional.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const SectionTitle({required this.title, this.subtitle, super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: textTheme.titleMedium?.copyWith(color: palette.onBackground)),
          if (subtitle != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                subtitle!,
                style: textTheme.bodySmall?.copyWith(color: palette.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Réplica de SmallAction (Compose): icono + label en color primario.
class SmallAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const SmallAction({required this.icon, required this.label, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

/// Muestra un SnackBar breve (equivalente a los toasts de la app original).
void showNicaToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
}
