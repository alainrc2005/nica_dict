import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../dictionary_database_provider.dart';
import 'manifest_client.dart';

/// Réplica de DownloadFullDictionaryWorker.kt ejecutada en-proceso (sin
/// WorkManager): descarga con reanudación, verificación SHA-256, descompresión
/// gzip en streaming e intercambio atómico del archivo.
class DownloadService {
  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/alainrc2005/nicadict-data/refs/heads/main/manifest.json';
  static const int safetyMarginBytes = 50 * 1024 * 1024;

  final DictionaryDatabaseProvider provider;
  final ManifestClient manifestClient;

  DownloadService(this.provider, this.manifestClient);

  bool _cancelled = false;
  HttpClientRequest? _activeRequest;

  /// Progreso actual (0-100) y mensaje de etapa, espejo del progress del worker.
  int progress = 0;
  String stage = 'downloading';

  void cancel() {
    _cancelled = true;
    try {
      _activeRequest?.abort();
    } catch (_) {}
  }

  Future<Directory> _downloadsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'downloads'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<DownloadOutcome> download({String manifestUrl = defaultManifestUrl}) async {
    _cancelled = false;
    progress = 0;
    stage = 'downloading';
    final downloadsDir = await _downloadsDir();
    final finalDb = await provider.fullFile;
    final dictDir = finalDb.parent;
    final gzTmp = File(p.join(downloadsDir.path, 'dictionary_full.db.gz.tmp'));
    final dbTmp = File(p.join(dictDir.path, 'dictionary_full.db.tmp'));

    try {
      final manifest = await manifestClient.fetch(manifestUrl);

      final available = await usableSpaceBytes(dictDir.path);
      final needed = manifest.compressedBytes + manifest.uncompressedBytes + safetyMarginBytes;
      if (available != null && available < needed) {
        throw DownloadException('Espacio insuficiente. Se requieren ~${formatBytes(needed)} libres.');
      }

      await _downloadWithResume(manifest.url, gzTmp, manifest.compressedBytes);

      stage = 'verifying';
      progress = 100;
      final actualSha = await _sha256(gzTmp);
      if (actualSha != manifest.sha256) {
        if (gzTmp.existsSync()) gzTmp.deleteSync();
        throw DownloadException('La verificación SHA-256 falló. Descarga cancelada.');
      }

      stage = 'installing';
      if (dbTmp.existsSync()) dbTmp.deleteSync();
      await _gunzip(gzTmp, dbTmp);
      if (!dbTmp.existsSync() || dbTmp.lengthSync() < 4096) {
        if (dbTmp.existsSync()) dbTmp.deleteSync();
        throw DownloadException('El paquete descargado está dañado.');
      }

      // Hot swap: cerrar BD activa y mover el temporal al lugar final.
      await provider.close();
      if (finalDb.existsSync()) {
        try {
          finalDb.deleteSync();
        } catch (_) {
          // best effort; el rename puede reemplazar en algunos dispositivos
        }
      }
      try {
        dbTmp.renameSync(finalDb.path);
      } catch (_) {
        // fallback: copia
        dbTmp.copySync(finalDb.path);
        dbTmp.deleteSync();
      }

      if (gzTmp.existsSync()) gzTmp.deleteSync();
      return DownloadSuccess(manifest.version);
    } on DownloadCancelled {
      if (dbTmp.existsSync()) dbTmp.deleteSync();
      return DownloadCancelledOutcome();
    } catch (e) {
      if (dbTmp.existsSync()) {
        try {
          dbTmp.deleteSync();
        } catch (_) {}
      }
      final msg = e is DownloadException ? e.message : null;
      return DownloadFailure(msg == null || msg.trim().isEmpty ? 'Error al descargar el diccionario.' : msg);
    }
  }

  Future<void> _downloadWithResume(String url, File outFile, int expectedBytes) async {
    var downloaded = outFile.existsSync() ? outFile.lengthSync() : 0;
    if (expectedBytes > 0 && downloaded > expectedBytes) {
      outFile.deleteSync();
      downloaded = 0;
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set('Accept-Encoding', 'identity');
      if (downloaded > 0) {
        request.headers.set('Range', 'bytes=$downloaded-');
      }
      _activeRequest = request;
      final response = await request.close();
      final code = response.statusCode;
      final append = code == HttpStatus.partialContent && downloaded > 0;
      if (code != HttpStatus.ok && code != HttpStatus.partialContent) {
        throw DownloadException('Descarga HTTP $code');
      }
      if (code == HttpStatus.ok && downloaded > 0) {
        // El servidor ignoró el range; reiniciar.
        outFile.deleteSync();
        downloaded = 0;
      }

      int total;
      if (append) {
        total = _parseTotalFromContentRange(response.headers.value('content-range'), downloaded) ??
            ((downloaded + (response.contentLength > 0 ? response.contentLength : 0)) > 0
                ? downloaded + (response.contentLength > 0 ? response.contentLength : 0)
                : expectedBytes);
      } else {
        total = response.contentLength > 0 ? response.contentLength : expectedBytes;
      }

      final raf = outFile.openSync(mode: append ? FileMode.append : FileMode.write);
      var lastProgress = -1;
      try {
        await for (final chunk in response.timeout(const Duration(seconds: 30))) {
          if (_cancelled) throw DownloadCancelled();
          raf.writeFromSync(chunk);
          downloaded += chunk.length;
          final p = total > 0 ? ((downloaded * 100) ~/ total).clamp(0, 100) : 0;
          if (p != lastProgress) {
            lastProgress = p;
            progress = p;
          }
        }
      } finally {
        raf.closeSync();
        _activeRequest = null;
      }
    } finally {
      client.close(force: true);
    }
  }

  int? _parseTotalFromContentRange(String? header, int already) {
    // bytes start-end/total
    if (header == null || header.trim().isEmpty) return null;
    final totalStr = header.split('/').last.trim();
    final total = int.tryParse(totalStr);
    return (total != null && total > 0) ? total : already;
  }

  Future<String> _sha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// Descompresión gzip en streaming (equivalente a GZIPInputStream).
  Future<void> _gunzip(File sourceGz, File targetDb) async {
    final decoder = ZLibDecoder(gzip: true);
    final raf = targetDb.openSync(mode: FileMode.write);
    final sink = decoder.startChunkedConversion(_RafSink(raf));
    try {
      await for (final chunk in sourceGz.openRead()) {
        if (_cancelled) throw DownloadCancelled();
        sink.add(chunk);
      }
      sink.close();
    } catch (_) {
      raf.closeSync();
      rethrow;
    }
  }

  /// Espacio usable vía `df -k`; null si no se puede determinar (se omite el check).
  static Future<int?> usableSpaceBytes(String path) async {
    try {
      final result = await Process.run('df', ['-k', path]);
      if (result.exitCode != 0) return null;
      final lines = (result.stdout as String).trim().split('\n');
      if (lines.length < 2) return null;
      final cols = lines[1].split(RegExp(r'\s+')).where((c) => c.isNotEmpty).toList();
      if (cols.length < 4) return null;
      final availableKb = int.tryParse(cols[3]);
      return availableKb == null ? null : availableKb * 1024;
    } catch (_) {
      return null;
    }
  }
}

String formatBytes(int bytes) {
  final mb = bytes / (1024.0 * 1024.0);
  if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
  return '${(mb < 1.0 ? 1.0 : mb).toStringAsFixed(0)} MB';
}

class DownloadException implements Exception {
  final String message;
  const DownloadException(this.message);
  @override
  String toString() => message;
}

class DownloadCancelled implements Exception {}

sealed class DownloadOutcome {
  const DownloadOutcome();
}

class DownloadSuccess extends DownloadOutcome {
  final int version;
  const DownloadSuccess(this.version);
}

class DownloadFailure extends DownloadOutcome {
  final String message;
  const DownloadFailure(this.message);
}

class DownloadCancelledOutcome extends DownloadOutcome {}

/// Adaptador RandomAccessFile -> [Sink] de bytes para la descompresión
/// gzip en streaming.
class _RafSink implements Sink<List<int>> {
  final RandomAccessFile _raf;
  _RafSink(this._raf);

  @override
  void add(List<int> data) => _raf.writeFromSync(data);

  @override
  void close() => _raf.closeSync();
}
