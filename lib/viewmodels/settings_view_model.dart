import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/dictionary_database_provider.dart';
import '../data/download/download_service.dart';
import '../data/download/manifest_client.dart';
import '../data/download/network_utils.dart';
import '../data/models.dart';
import '../data/user_preferences_repository.dart';

/// Réplica de SettingsViewModel.kt. WorkManager se sustituye por el
/// DownloadService en-proceso; el mapeo de estados del worker se conserva.
class SettingsViewModel extends ChangeNotifier {
  final UserPreferencesRepository prefs;
  final DictionaryDatabaseProvider provider;
  final ManifestClient manifestClient;
  final DownloadService downloadService;

  SettingsViewModel(
    this.prefs,
    this.provider,
    this.manifestClient,
    this.downloadService,
  );

  String activeFileName = DictionaryPackage.core.fileName;
  int activeVersion = 0;
  bool wifiOnly = true;
  String englishAccent = 'US';
  String spanishLocaleTag = 'es-NI';
  double ttsRate = 1.0;
  AppThemeMode themeMode = AppThemeMode.system;
  DownloadManifest? manifest;
  bool isCheckingManifest = false;
  bool downloadRunning = false;
  int downloadProgress = 0;
  String downloadMessage = '';
  String? error;
  String? info;

  String get activeLabel =>
      activeFileName == DictionaryPackage.full.fileName ? 'Completo' : 'Básico';

  Timer? _progressTimer;
  void Function()? _prefsListener;

  void start() {
    _syncFromPrefs();
    _prefsListener = () {
      _syncFromPrefs();
      notifyListeners();
    };
    prefs.notifier.addListener(_prefsListener!);
    unawaited(_bootstrap());
  }

  void _syncFromPrefs() {
    final p = prefs.value;
    activeFileName = p.activeDictFile;
    activeVersion = p.activeDictVersion;
    wifiOnly = p.wifiOnly;
    englishAccent = p.englishAccent;
    spanishLocaleTag = p.spanishLocaleTag;
    ttsRate = p.ttsRate;
    themeMode = p.themeMode;
  }

  Future<void> _bootstrap() async {
    try {
      await provider.ensureCoreReady();
      await _reconcileActivePackage();
    } catch (_) {}
  }

  Future<void> _reconcileActivePackage() async {
    final fullFile = await provider.fullFile;
    final fullExists = await fullFile.exists();
    if (fullExists && activeFileName != DictionaryPackage.full.fileName) {
      await prefs.setActiveDictionary(DictionaryPackage.full.fileName, activeVersion);
    } else if (!fullExists && activeFileName == DictionaryPackage.full.fileName) {
      await prefs.setActiveDictionary(DictionaryPackage.core.fileName, 0);
    }
    notifyListeners();
  }

  void clearMessage() {
    error = null;
    info = null;
    notifyListeners();
  }

  void reportLocalError(String message) {
    error = message;
    notifyListeners();
  }

  Future<void> checkManifest([
    String manifestUrl = DownloadService.defaultManifestUrl,
  ]) async {
    isCheckingManifest = true;
    error = null;
    notifyListeners();
    try {
      final m = await manifestClient.fetch(manifestUrl);
      manifest = m;
      info = 'Manifest v${m.version} listo.';
    } catch (e) {
      error = _errText(e, 'No se pudo leer el manifest.');
    }
    isCheckingManifest = false;
    notifyListeners();
  }

  Future<void> setWifiOnly(bool enabled) => prefs.setWifiOnly(enabled);
  Future<void> setEnglishAccent(String accent) =>
      prefs.setEnglishAccent(accent);
  Future<void> setSpanishLocaleTag(String tag) =>
      prefs.setSpanishLocaleTag(tag);
  Future<void> setTtsRate(double rate) => prefs.setTtsRate(rate);
  Future<void> setThemeMode(AppThemeMode mode) => prefs.setThemeMode(mode);

  /// Devuelve (puedeIniciar, mensajeDeError).
  Future<(bool, String?)> canStartDownload(
    DownloadManifest manifest, {
    bool allowMetered = false,
  }) async {
    if (!await NetworkUtils.isOnline()) {
      return (false, 'No hay conexión a internet.');
    }
    if (!allowMetered && !await NetworkUtils.isWifiConnected()) {
      return (false, 'Solo Wi-Fi está activado y no estás en Wi-Fi.');
    }
    final needed =
        manifest.compressedBytes + manifest.uncompressedBytes + DownloadService.safetyMarginBytes;
    final docs = await provider.fullFile;
    final available = await DownloadService.usableSpaceBytes(docs.parent.path);
    if (available != null && available < needed) {
      return (
        false,
        'Espacio insuficiente. Libre: ${formatBytes(available)}. Requerido: '
            '${formatBytes(needed)} (incluye ~50 MB de margen para el intercambio seguro).',
      );
    }
    return (true, null);
  }

  Future<void> startDownload([
    String manifestUrl = DownloadService.defaultManifestUrl,
    bool allowMetered = false,
  ]) async {
    if (wifiOnly && !allowMetered && !await NetworkUtils.isWifiConnected()) {
      error = "Estás en datos móviles y 'Solo Wi-Fi' está activado.";
      notifyListeners();
      return;
    }
    downloadRunning = true;
    downloadProgress = 0;
    downloadMessage = 'Iniciando descarga...';
    info = 'Descarga en segundo plano iniciada.';
    notifyListeners();
    _startProgressPolling();
    final outcome = await downloadService.download(manifestUrl: manifestUrl);
    _stopProgressPolling();
    await _applyOutcome(outcome);
  }

  void cancelDownload() {
    downloadService.cancel();
    downloadRunning = false;
    downloadMessage = '';
    info = 'Descarga cancelada.';
    notifyListeners();
  }

  Future<void> revertToCore() async {
    try {
      await provider.deleteFullPackage();
      await prefs.setActiveDictionary(DictionaryPackage.core.fileName, 0);
      info = 'Volviste al paquete básico.';
      error = null;
    } catch (e) {
      error = 'No se pudo volver al paquete básico: ${_errText(e)}';
    }
    notifyListeners();
  }

  void _startProgressPolling() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      downloadProgress = downloadService.progress;
      downloadMessage = switch (downloadService.stage) {
        'verifying' => 'Verificando archivo...',
        'installing' => 'Instalando diccionario...',
        _ => 'Descargando paquete completo... $downloadProgress%',
      };
      notifyListeners();
    });
  }

  void _stopProgressPolling() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  Future<void> _applyOutcome(DownloadOutcome outcome) async {
    switch (outcome) {
      case DownloadSuccess(:final version):
        downloadRunning = false;
        downloadProgress = 100;
        downloadMessage = 'Diccionario completo instalado.';
        final installed = await (await provider.fullFile).exists();
        if (installed) {
          await prefs.setActiveDictionary(DictionaryPackage.full.fileName, version);
          info = 'Paquete completo instalado (v$version).';
          error = null;
        } else {
          error = 'La descarga terminó pero no se encontró el paquete instalado.';
        }
      case DownloadFailure(:final message):
        downloadRunning = false;
        downloadMessage = '';
        error = message;
      case DownloadCancelledOutcome():
        downloadRunning = false;
        downloadMessage = '';
        info = 'Descarga cancelada.';
    }
    notifyListeners();
  }

  static String _errText(Object e, [String fallback = '']) {
    final s = e.toString();
    if (s.startsWith('Exception: ')) return s.substring('Exception: '.length);
    if (s.trim().isEmpty) return fallback;
    return s;
  }

  @override
  void dispose() {
    _stopProgressPolling();
    if (_prefsListener != null) prefs.notifier.removeListener(_prefsListener!);
    super.dispose();
  }
}
