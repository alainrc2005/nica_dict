import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:unorm_dart/unorm_dart.dart';

import 'models.dart';

/// Réplica de DictionaryDatabaseProvider.kt: copia el asset del diccionario al
/// almacenamiento interno, valida esquema y abre la BD activa en solo-lectura.
class DictionaryDatabaseProvider {
  static const int coreDbVersion = 3;
  static const String coreAssetName = 'dictionary_core.db';
  static const Set<String> requiredColumns = {
    'id',
    'lang',
    'word',
    'word_norm',
    'ipa',
    'pos',
    'translation',
    'definitions',
    'synonyms',
    'examples',
  };

  final _mutex = _AsyncMutex();
  Database? _db;
  String? _activeFileName;

  Future<Directory> get _dictDir async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'dict'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<File> get coreFile async => File(p.join((await _dictDir).path, DictionaryPackage.core.fileName));
  Future<File> get fullFile async => File(p.join((await _dictDir).path, DictionaryPackage.full.fileName));
  Future<File> get coreVersionFile async => File('${(await coreFile).path}.version');

  /// Réplica fiel del original: este método NO toma el mutex (solo
  /// open/close/deleteFullPackage lo hacen). open() ya lo tiene tomado y llama
  /// a ensureCoreReady(); envolverlo aquí causaba deadlock (el mutex interno
  /// no es reentrante) y la búsqueda colgaba sin resultados ni excepción.
  Future<File> ensureCoreReady() async {
    final dir = await _dictDir;
    final core = File(p.join(dir.path, DictionaryPackage.core.fileName));
    final versionFile = File('${core.path}.version');
    int currentVersion = 0;
    if (versionFile.existsSync()) {
      currentVersion = int.tryParse((await versionFile.readAsString()).trim()) ?? 0;
    }
    final needsCopy = !core.existsSync() ||
        (await core.length()) < 4096 ||
        currentVersion < coreDbVersion;
    if (needsCopy) {
      final tmp = File('${core.path}.tmp');
      await _copyBundledCore(tmp);
      if (core.existsSync()) await core.delete();
      try {
        await tmp.rename(core.path);
      } catch (_) {
        // Fallback copy when rename fails.
        await tmp.copy(core.path);
        await tmp.delete();
      }
      await versionFile.writeAsString('$coreDbVersion');
    }
    return core;
  }

  Future<void> _copyBundledCore(File target) async {
    if (target.existsSync()) await target.delete();
    final data = await rootBundle.load('assets/$coreAssetName');
    await target.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true);
    final hasExpectedSchema = await _hasExpectedSchema(target);
    if (!hasExpectedSchema) {
      if (target.existsSync()) await target.delete();
      throw StateError('El asset $coreAssetName no tiene el esquema esperado.');
    }
  }

  Future<bool> _hasExpectedSchema(File file) async {
    try {
      final db = await openDatabase(file.path, readOnly: true, singleInstance: false);
      try {
        final rows = await db.rawQuery('PRAGMA table_info(entries)');
        final cols = rows.map((r) => r['name'] as String).toSet();
        return requiredColumns.every(cols.contains);
      } finally {
        await db.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Abre (o reutiliza) la BD de diccionario activa en modo solo-lectura.
  Future<Database> open(String fileName) {
    return _mutex.protect(() async {
      await ensureCoreReady();
      final dir = await _dictDir;
      final full = File(p.join(dir.path, DictionaryPackage.full.fileName));
      final safeName = fileName == DictionaryPackage.full.fileName && full.existsSync()
          ? DictionaryPackage.full.fileName
          : DictionaryPackage.core.fileName;
      final current = _db;
      if (current != null && _activeFileName == safeName) return current;
      try {
        await current?.close();
      } catch (_) {}
      final file = File(p.join(dir.path, safeName));
      final opened = await openDatabase(file.path, readOnly: true, singleInstance: false);
      _db = opened;
      _activeFileName = safeName;
      return opened;
    });
  }

  Future<void> close() {
    return _mutex.protect(() async {
      try {
        await _db?.close();
      } catch (_) {}
      _db = null;
      _activeFileName = null;
    });
  }

  Future<DictionaryPackage> activePackage(String fileName) async {
    await ensureCoreReady();
    final full = await fullFile;
    return fileName == DictionaryPackage.full.fileName && full.existsSync()
        ? DictionaryPackage.full
        : DictionaryPackage.core;
  }

  Future<bool> deleteFullPackage() {
    return _mutex.protect(() async {
      final full = await fullFile;
      if (_activeFileName == DictionaryPackage.full.fileName) {
        try {
          await _db?.close();
        } catch (_) {}
        _db = null;
        _activeFileName = null;
      }
      if (full.existsSync()) {
        await full.delete();
        return true;
      }
      return false;
    });
  }

  /// Minúsculas, sin tildes/diacríticos y sin espacios extra.
  static String normalizeForFts(String input) {
    final decomposed = nfd(input.trim().toLowerCase());
    final sb = StringBuffer();
    for (final rune in decomposed.runes) {
      if (!_isNonSpacingMark(rune)) sb.writeCharCode(rune);
    }
    return sb.toString()
        .replaceAll(RegExp(r"[^\p{L}\p{Nd}\s'-]", unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool hasSpanishHints(String input) {
    final s = input.toLowerCase();
    return RegExp(r'[áéíóúüñ¿¡]').hasMatch(s) ||
        RegExp(r'\b(el|la|los|las|de|que|y|en|un|una|por|para|con|no|hola|gracias|como|qué|donde|dónde)\b')
            .hasMatch(s);
  }

  /// Equivalente a Character.getType(ch) == Character.NON_SPACING_MARK (categoría
  /// Unicode Mn). Cubre los bloques de marcas combinantes que la descomposición
  /// NFD puede producir para entradas reales (latino/griego/cirílico/etc.).
  static bool _isNonSpacingMark(int rune) {
    const ranges = <List<int>>[
      [0x0300, 0x036F], // Combining Diacritical Marks
      [0x0483, 0x0487], // Combining Diacritical Marks for Cyrillic supplement
      [0x0610, 0x061A],
      [0x064B, 0x065F],
      [0x0670, 0x0670],
      [0x06D6, 0x06DC],
      [0x06DF, 0x06E4],
      [0x06E7, 0x06E8],
      [0x06EA, 0x06ED],
      [0x0711, 0x0711],
      [0x0730, 0x074A],
      [0x07A6, 0x07B0],
      [0x07EB, 0x07F3],
      [0x0816, 0x0819],
      [0x081B, 0x0823],
      [0x0825, 0x0827],
      [0x0829, 0x082D],
      [0x0859, 0x085B],
      [0x08D3, 0x08E1],
      [0x20D0, 0x20F0],
      [0xFE20, 0xFE2F],
    ];
    for (final r in ranges) {
      if (rune >= r[0] && rune <= r[1]) return true;
    }
    return false;
  }
}

/// Mutex asíncrono mínimo (equivalente a kotlinx.coroutines.sync.Mutex).
class _AsyncMutex {
  Future<void> _lock = Future.value();

  Future<T> protect<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final previous = _lock;
    _lock = completer.future.then<void>((_) {}, onError: (Object _) {});
    previous.whenComplete(() async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }
}