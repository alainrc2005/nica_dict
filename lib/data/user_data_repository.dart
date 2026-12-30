import 'dart:async';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Réplica de UserDataRepository.kt (Room → sqflite). Mantiene un broadcast
/// de cambios para que los ViewModels reaccionen igual que a los Flows.
class UserDataRepository {
  static const int _dbVersion = 1;
  static const int _dayMs = 24 * 60 * 60 * 1000;

  final _changes = StreamController<void>.broadcast();
  Database? _db;
  Future<Database>? _openFuture;

  Stream<void> get changes => _changes.stream;

  Future<Database> _open() {
    final db = _db;
    if (db != null) return Future.value(db);
    return _openFuture ??= _openInternal();
  }

  Future<Database> _openInternal() async {
    try {
      final path = await getDatabasesPath();
      final opened = await openDatabase(
        '$path/user_data.db',
        version: _dbVersion,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE search_history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              query TEXT NOT NULL,
              lang TEXT NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE favorites (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              word TEXT NOT NULL,
              lang TEXT NOT NULL,
              translation TEXT NOT NULL,
              ipa TEXT,
              pos TEXT,
              examples TEXT,
              createdAt INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE flashcard_progress (
              itemId TEXT PRIMARY KEY,
              sourceType TEXT NOT NULL,
              easeFactor REAL NOT NULL,
              intervalDays INTEGER NOT NULL,
              repetitions INTEGER NOT NULL,
              nextReviewAt INTEGER NOT NULL
            )
          ''');
        },
      );
      _db = opened;
      return opened;
    } catch (e) {
      _openFuture = null;
      rethrow;
    }
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<List<SearchHistoryItem>> observeHistory({int limit = 50}) async {
    final db = await _open();
    final rows = await db.query(
      'search_history',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows.map(_toHistory).toList();
  }

  Future<List<FavoriteItem>> observeFavorites() async {
    final db = await _open();
    final rows = await db.query('favorites', orderBy: 'createdAt DESC');
    return rows.map(_toFavorite).toList();
  }

  Future<bool> isFavorite(String word, String lang) async {
    final db = await _open();
    final rows = await db.query(
      'favorites',
      where: 'word = ? AND lang = ?',
      whereArgs: [word, lang],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<FlashcardProgress>> observeProgress() async {
    final db = await _open();
    final rows = await db.query('flashcard_progress');
    return rows.map(_toProgress).toList();
  }

  Future<void> addHistory(String query, String lang) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final db = await _open();
    final batch = db.batch();
    batch.delete('search_history', where: 'query = ? AND lang = ?', whereArgs: [q, lang]);
    batch.insert('search_history', {
      'query': q,
      'lang': lang,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
    await batch.commit(noResult: true);
    _notify();
  }

  Future<void> clearHistory() async {
    final db = await _open();
    await db.delete('search_history');
    _notify();
  }

  Future<bool> toggleFavorite({
    required String word,
    required String lang,
    required String translation,
    String? ipa,
    String? pos,
    String? examples,
  }) async {
    final db = await _open();
    final existing = await db.query(
      'favorites',
      where: 'word = ? AND lang = ?',
      whereArgs: [word, lang],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await db.delete('favorites', where: 'id = ?', whereArgs: [existing.first['id']]);
      _notify();
      return false;
    }
    await db.insert('favorites', {
      'word': word,
      'lang': lang,
      'translation': translation,
      'ipa': ipa,
      'pos': pos,
      'examples': examples,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
    _notify();
    return true;
  }

  Future<void> removeFavorite(int id) async {
    final db = await _open();
    await db.delete('favorites', where: 'id = ?', whereArgs: [id]);
    _notify();
  }

  /// SM-2 simplificado para estudio offline (réplica de recordReview).
  Future<void> recordReview(String itemId, String sourceType, int quality) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final db = await _open();
    final rows = await db.query('flashcard_progress', where: 'itemId = ?', whereArgs: [itemId], limit: 1);
    final current = rows.isEmpty
        ? FlashcardProgress(itemId: itemId, sourceType: sourceType)
        : _toProgress(rows.first);
    final next = applySm2(current, quality, now);
    await db.insert(
      'flashcard_progress',
      {
        'itemId': next.itemId,
        'sourceType': next.sourceType,
        'easeFactor': next.easeFactor,
        'intervalDays': next.intervalDays,
        'repetitions': next.repetitions,
        'nextReviewAt': next.nextReviewAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _notify();
  }

  /// Cálculo SM-2 puro (sin base de datos), usado por [recordReview].
  static FlashcardProgress applySm2(FlashcardProgress current, int quality, int nowMs) {
    final q = quality.clamp(0, 5);
    if (q < 3) {
      return current.copyWith(
        repetitions: 0,
        intervalDays: 1,
        easeFactor: (current.easeFactor - 0.2).clamp(1.3, double.infinity),
        nextReviewAt: nowMs + _dayMs,
      );
    }
    final newEase = (current.easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)))
        .clamp(1.3, double.infinity);
    final newReps = current.repetitions + 1;
    final newInterval = switch (newReps) {
      1 => 1,
      2 => 3,
      _ => (current.intervalDays * newEase).round().clamp(1, 1 << 30),
    };
    return current.copyWith(
      repetitions: newReps,
      intervalDays: newInterval,
      easeFactor: newEase,
      nextReviewAt: nowMs + newInterval * _dayMs,
    );
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    _openFuture = null;
    if (db != null) await db.close();
  }

  SearchHistoryItem _toHistory(Map<String, Object?> row) => SearchHistoryItem(
    id: (row['id'] as int?) ?? 0,
    query: row['query'] as String? ?? '',
    lang: row['lang'] as String? ?? '',
    timestamp: (row['timestamp'] as int?) ?? 0,
  );

  FavoriteItem _toFavorite(Map<String, Object?> row) => FavoriteItem(
    id: (row['id'] as int?) ?? 0,
    word: row['word'] as String? ?? '',
    lang: row['lang'] as String? ?? '',
    translation: row['translation'] as String? ?? '',
    ipa: row['ipa'] as String?,
    pos: row['pos'] as String?,
    examples: row['examples'] as String?,
    createdAt: (row['createdAt'] as int?) ?? 0,
  );

  FlashcardProgress _toProgress(Map<String, Object?> row) => FlashcardProgress(
    itemId: row['itemId'] as String? ?? '',
    sourceType: row['sourceType'] as String? ?? 'favorite',
    easeFactor: (row['easeFactor'] as num?)?.toDouble() ?? 2.5,
    intervalDays: (row['intervalDays'] as int?) ?? 0,
    repetitions: (row['repetitions'] as int?) ?? 0,
    nextReviewAt: (row['nextReviewAt'] as int?) ?? 0,
  );
}
