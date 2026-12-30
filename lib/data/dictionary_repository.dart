import 'package:sqflite/sqflite.dart';

import 'dictionary_database_provider.dart';
import 'models.dart';

/// Réplica de DictionaryRepository.kt: búsqueda FTS4 por prefijo con fallback
/// LIKE y orden exacto→prefijo→resto, longitud y alfabético.
class DictionaryRepository {
  final DictionaryDatabaseProvider provider;

  const DictionaryRepository(this.provider);

  Future<List<DictionaryEntry>> search(
    String query,
    SearchDirection direction,
    String activeFileName, {
    int limit = 60,
  }) async {
    final normalized = DictionaryDatabaseProvider.normalizeForFts(query);
    if (normalized.trim().isEmpty) return [];

    Database db;
    try {
      db = await provider.open(activeFileName);
    } catch (_) {
      return [];
    }
    final langs = direction.resolveLangs(DictionaryDatabaseProvider.hasSpanishHints(normalized));
    final langPlaceholders = langs.map((_) => '?').join(',');
    final matchExpr = _buildMatchExpr(normalized);
    if (matchExpr == null) return [];

    // Prefer FTS4 prefix search; fallback to LIKE for very short/odd inputs.
    final ftsSql = '''
            SELECT e.id, e.lang, e.word, e.word_norm, e.ipa, e.pos, e.translation, e.definitions, e.synonyms, e.examples
            FROM entries e
            JOIN entries_fts f ON e.id = f.docid
            WHERE f.entries_fts MATCH ?
              AND e.lang IN ($langPlaceholders)
            ORDER BY
              CASE WHEN e.word_norm = ? THEN 0
                   WHEN e.word_norm LIKE ? THEN 1
                   ELSE 2 END,
              length(e.word_norm),
              e.word
            LIMIT ?
        ''';

    final ftsArgs = <Object?>[
      matchExpr,
      ...langs,
      normalized,
      '$normalized%',
      limit,
    ];

    try {
      final rows = await db.rawQuery(ftsSql, ftsArgs);
      return rows.map(_toEntry).toList();
    } catch (_) {
      final likeSql = '''
            SELECT e.id, e.lang, e.word, e.word_norm, e.ipa, e.pos, e.translation, e.definitions, e.synonyms, e.examples
            FROM entries e
            WHERE e.lang IN ($langPlaceholders)
              AND (e.word_norm LIKE ? OR e.translation LIKE ?)
            ORDER BY
              CASE WHEN e.word_norm = ? THEN 0
                   WHEN e.word_norm LIKE ? THEN 1
                   ELSE 2 END,
              length(e.word_norm),
              e.word
            LIMIT ?
        ''';
      final likePattern = '%$normalized%';
      final prefix = '$normalized%';
      final likeArgs = <Object?>[
        ...langs,
        prefix,
        likePattern,
        normalized,
        prefix,
        limit,
      ];
      try {
        final rows = await db.rawQuery(likeSql, likeArgs);
        return rows.map(_toEntry).toList();
      } catch (_) {
        return [];
      }
    }
  }

  Future<DictionaryEntry?> getById(int id, String activeFileName) async {
    Database db;
    try {
      db = await provider.open(activeFileName);
    } catch (_) {
      return null;
    }
    const sql = '''
            SELECT id, lang, word, word_norm, ipa, pos, translation, definitions, synonyms, examples
            FROM entries WHERE id = ? LIMIT 1
        ''';
    try {
      final rows = await db.rawQuery(sql, [id]);
      if (rows.isEmpty) return null;
      return _toEntry(rows.first);
    } catch (_) {
      return null;
    }
  }

  String? _buildMatchExpr(String normalized) {
    final tokens = normalized
        .split(' ')
        .map((t) => t.replaceAll(RegExp(r'[^\p{L}\p{Nd}]', unicode: true), ''))
        .where((t) => t.trim().isNotEmpty)
        .toList();
    if (tokens.isEmpty) return null;
    // Prefix search per token; FTS4 syntax: token*
    return tokens.map((t) => '$t*').join(' ');
  }

  DictionaryEntry _toEntry(Map<String, Object?> row) {
    return DictionaryEntry(
      id: (row['id'] as int?) ?? 0,
      lang: row['lang'] as String? ?? '',
      word: row['word'] as String? ?? '',
      wordNorm: row['word_norm'] as String? ?? '',
      ipa: row['ipa'] as String?,
      pos: row['pos'] as String?,
      translation: row['translation'] as String? ?? '',
      definitions: row['definitions'] as String?,
      synonyms: row['synonyms'] as String?,
      examples: row['examples'] as String?,
    );
  }
}
