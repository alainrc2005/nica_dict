import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/download/download_service.dart';
import '../data/download/network_utils.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/settings_view_model.dart';
import 'common_ui.dart';

/// Channel nativo para los intents de TTS (flutter_tts 4.x no expone
/// installVoiceData/openSettings): ver MainActivity.kt.
const MethodChannel _ttsChannel = MethodChannel('nica_dict/tts');

/// Réplica de SettingsScreen.kt: diccionario activo + descarga del paquete
/// completo, apariencia, pronunciación (TTS) y acerca de.
class SettingsScreen extends StatelessWidget {
  final SettingsViewModel viewModel;
  const SettingsScreen({required this.viewModel, super.key});

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                'Ajustes',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              _DictionaryCard(vm: vm),
              _AppearanceCard(vm: vm),
              _TtsCard(vm: vm),
              const _AboutCard(),
            ],
          ),
        );
      },
    );
  }
}

/// Tarjeta del diccionario activo: versión, comprobación del manifest,
/// descarga del paquete completo y conmutador Solo Wi-Fi.
class _DictionaryCard extends StatelessWidget {
  final SettingsViewModel vm;
  const _DictionaryCard({required this.vm});

  Future<void> _onDownloadPressed(BuildContext context) async {
    final m = vm.manifest;
    if (m == null) {
      await vm.checkManifest();
      return;
    }
    final wifi = await NetworkUtils.isWifiConnected();
    final allowMetered = !vm.wifiOnly;
    if (!wifi && allowMetered) {
      if (!context.mounted) return;
      await _showMobileConfirm(context, m);
      return;
    }
    final (ok, err) = await vm.canStartDownload(m, allowMetered: allowMetered);
    if (ok) {
      await vm.startDownload(DownloadService.defaultManifestUrl, allowMetered);
    } else {
      vm.reportLocalError(err ?? 'No se puede iniciar la descarga.');
    }
  }

  Future<void> _showMobileConfirm(BuildContext context, DownloadManifest m) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Descargar con datos móviles'),
        content: Text(
          'No estás en Wi-Fi. La descarga usará datos móviles '
          '(${formatBytes(m.compressedBytes)}). ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              vm.startDownload(DownloadService.defaultManifestUrl, true);
            },
            child: const Text('Descargar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showRevertConfirm(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Volver a versión básica'),
        content: const Text(
          'Esto borrará el paquete completo descargado y liberará espacio. '
          'Tus favoritos e historial no se tocan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              vm.revertToCore();
            },
            child: const Text('Volver a básica'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final manifest = vm.manifest;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Diccionario activo', style: textTheme.titleMedium),
                NicaBadge(
                  text: vm.activeLabel,
                  accent: vm.activeLabel == 'Completo',
                ),
              ],
            ),
            Text(
              'Paquete básico incluido en la app (60,000 entradas). El '
              'paquete completo (202,980 entradas) se descarga solo si tú lo '
              'pides: ~37.5 MB de descarga y ~91 MB al instalar (v1).',
              style: textTheme
                  .bodyMedium
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
            Text(
              'Recomendado: ~180 MB libres durante la descarga/instalación '
              '(swap seguro).',
              style: textTheme
                  .bodySmall
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
            if (vm.activeVersion > 0)
              Text(
                'Versión instalada: v${vm.activeVersion}',
                style: textTheme
                    .bodySmall
                    ?.copyWith(color: palette.primary),
              ),
            Row(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: vm.isCheckingManifest ? null : vm.checkManifest,
                  child: Text(
                    vm.isCheckingManifest ? 'Consultando...' : 'Buscar actualización',
                  ),
                ),
                if (vm.activeFileName == DictionaryPackage.full.fileName)
                  OutlinedButton(
                    onPressed: vm.downloadRunning ? null : () => _showRevertConfirm(context),
                    child: const Text('Volver a básico'),
                  ),
              ],
            ),
            if (manifest != null)
              Text(
                'Disponible: v${manifest.version} · '
                '${formatBytes(manifest.compressedBytes)} descarga / '
                '${formatBytes(manifest.uncompressedBytes)} instalado',
                style: textTheme
                    .bodySmall
                    ?.copyWith(color: palette.onSurfaceVariant),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Solo Wi-Fi'),
                      Text(
                        'Evita consumir datos móviles al descargar.',
                        style: textTheme
                            .bodySmall
                            ?.copyWith(color: palette.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: vm.wifiOnly,
                  onChanged: (value) => vm.setWifiOnly(value),
                ),
              ],
            ),
            if (vm.downloadRunning) ...[
              LinearProgressIndicator(value: vm.downloadProgress / 100.0),
              Text(
                vm.downloadMessage.isEmpty ? 'Descargando...' : vm.downloadMessage,
                style: textTheme.bodySmall,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: vm.cancelDownload,
                  child: const Text('Cancelar descarga'),
                ),
              ),
            ] else if (vm.activeFileName != DictionaryPackage.full.fileName ||
                (manifest != null && manifest.version > vm.activeVersion))
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: vm.isCheckingManifest ? null : () => _onDownloadPressed(context),
                  child: Text(
                    vm.manifest == null
                        ? 'Consultar paquete completo'
                        : 'Descargar paquete completo',
                  ),
                ),
              ),
            if (vm.error != null)
              Text(
                vm.error!,
                style: textTheme
                    .bodySmall
                    ?.copyWith(color: palette.error),
              ),
            if (vm.info != null)
              Text(
                vm.info!,
                style: textTheme
                    .bodySmall
                    ?.copyWith(color: palette.success),
              ),
          ],
        ),
      ),
    );
  }
}


/// Tarjeta de apariencia: modo de tema Sistema/Claro/Oscuro.
class _AppearanceCard extends StatelessWidget {
  final SettingsViewModel vm;
  const _AppearanceCard({required this.vm});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text('Apariencia', style: textTheme.titleMedium),
            Text(
              'Modo de tema',
              style: textTheme
                  .labelLarge
                  ?.copyWith(color: palette.primary),
            ),
            Row(
              spacing: 8,
              children: [
                _SelectChip(
                  label: 'Sistema',
                  selected: vm.themeMode == AppThemeMode.system,
                  onPressed: () => vm.setThemeMode(AppThemeMode.system),
                ),
                _SelectChip(
                  label: 'Claro',
                  selected: vm.themeMode == AppThemeMode.light,
                  onPressed: () => vm.setThemeMode(AppThemeMode.light),
                ),
                _SelectChip(
                  label: 'Oscuro',
                  selected: vm.themeMode == AppThemeMode.dark,
                  onPressed: () => vm.setThemeMode(AppThemeMode.dark),
                ),
              ],
            ),
            Text(
              'Claro usa tonos suaves tipo papel para lectura cómoda; '
              'oscuro mantiene el estilo NicaDict.',
              style: textTheme
                  .bodySmall
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de pronunciación: acentos de inglés/español, velocidad y botón
/// de ajustes de voz (intents nativos vía MethodChannel).
class _TtsCard extends StatelessWidget {
  final SettingsViewModel vm;
  const _TtsCard({required this.vm});

  Future<void> _openVoiceSettings() async {
    try {
      final installed = await _ttsChannel.invokeMethod<bool>('installData');
      if (installed != true) {
        await _ttsChannel.invokeMethod<bool>('openSettings');
      }
    } catch (_) {
      // El original usa runCatching{} sin log: fallos silenciados.
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text('Pronunciación (TTS)', style: textTheme.titleMedium),
            Text(
              'Acento de inglés',
              style: textTheme
                  .labelLarge
                  ?.copyWith(color: palette.primary),
            ),
            Row(
              spacing: 8,
              children: [
                _SelectChip(
                  label: 'US',
                  selected: vm.englishAccent == 'US',
                  onPressed: () => vm.setEnglishAccent('US'),
                ),
                _SelectChip(
                  label: 'UK',
                  selected: vm.englishAccent == 'UK',
                  onPressed: () => vm.setEnglishAccent('UK'),
                ),
              ],
            ),
            Text(
              'Acento de español',
              style: textTheme
                  .labelLarge
                  ?.copyWith(color: palette.primary),
            ),
            Row(
              spacing: 8,
              children: [
                _SelectChip(
                  label: 'NI',
                  selected: vm.spanishLocaleTag == 'es-NI',
                  onPressed: () => vm.setSpanishLocaleTag('es-NI'),
                ),
                _SelectChip(
                  label: 'MX',
                  selected: vm.spanishLocaleTag == 'es-MX',
                  onPressed: () => vm.setSpanishLocaleTag('es-MX'),
                ),
                _SelectChip(
                  label: 'ES',
                  selected: vm.spanishLocaleTag == 'es-ES',
                  onPressed: () => vm.setSpanishLocaleTag('es-ES'),
                ),
              ],
            ),
            Text(
              'Velocidad',
              style: textTheme
                  .labelLarge
                  ?.copyWith(color: palette.primary),
            ),
            Row(
              spacing: 8,
              children: [
                _SelectChip(
                  label: 'Lenta 0.65x',
                  selected: vm.ttsRate == 0.65,
                  onPressed: () => vm.setTtsRate(0.65),
                ),
                _SelectChip(
                  label: 'Normal 1.0x',
                  selected: vm.ttsRate == 1.0,
                  onPressed: () => vm.setTtsRate(1.0),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _openVoiceSettings,
                child: const Text('Instalar / abrir ajustes de voz'),
              ),
            ),
            Text(
              'Si no escuchas inglés offline, instala datos de voz en los '
              'ajustes de TTS del sistema.',
              style: textTheme
                  .bodySmall
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta informativa 'Acerca de NicaDict'.
class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              'Acerca de NicaDict',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'NicaDict by Nicasoph. Diccionario y estudio EN↔ES 100% '
              'offline para uso diario.',
              style: TextStyle(color: palette.onSurfaceVariant),
            ),
            Text(
              '• Sin anuncios, sin cuentas, sin límites diarios.',
              style: TextStyle(color: palette.onSurfaceVariant),
            ),
            Text(
              '• Sin analítica ni telemetría.',
              style: TextStyle(color: palette.onSurfaceVariant),
            ),
            Text(
              '• El permiso de Internet se usa SOLO cuando tú tocas '
              '"Descargar paquete completo" en Ajustes. La búsqueda, frases, '
              'audio TTS y estudio funcionan en modo avión.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: palette.success),
            ),
            const SizedBox(height: 4),
            Text(
              'Privacidad primero. Hecho para Nicaragua.',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: palette.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip de selección estilo Compose SelectChip: relleno cuando está
/// seleccionado, contorno cuando no.
class _SelectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return selected
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton(onPressed: onPressed, child: Text(label));
  }
}

