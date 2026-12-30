import 'package:flutter_test/flutter_test.dart';
import 'package:nica_dict_flutter/data/dictionary_database_provider.dart';

void main() {
  group('normalizeForFts', () {
    test('strips accents via NFD', () {
      expect(DictionaryDatabaseProvider.normalizeForFts('corazón'), 'corazon');
      expect(DictionaryDatabaseProvider.normalizeForFts('Niña'), 'nina');
      expect(DictionaryDatabaseProvider.normalizeForFts('café'), 'cafe');
    });

    test('lowercases and trims', () {
      expect(DictionaryDatabaseProvider.normalizeForFts('  HOUSE  '), 'house');
    });

    test('collapses whitespace runs', () {
      expect(DictionaryDatabaseProvider.normalizeForFts('a  b\tc'), 'a b c');
    });

    test('keeps letters, digits, apostrophes and hyphens', () {
      expect(
        DictionaryDatabaseProvider.normalizeForFts("don't re-start 123"),
        "don't re-start 123",
      );
    });

    test('replaces punctuation with spaces', () {
      expect(DictionaryDatabaseProvider.normalizeForFts('hola, ¿qué?'), 'hola que');
    });
  });

  group('hasSpanishHints', () {
    test('detects accented characters', () {
      expect(DictionaryDatabaseProvider.hasSpanishHints('corazón'), isTrue);
      expect(DictionaryDatabaseProvider.hasSpanishHints('¿cómo estás?'), isTrue);
    });

    test('detects common Spanish words', () {
      expect(DictionaryDatabaseProvider.hasSpanishHints('hola'), isTrue);
      expect(DictionaryDatabaseProvider.hasSpanishHints('gracias'), isTrue);
    });

    test('returns false for pure English', () {
      expect(DictionaryDatabaseProvider.hasSpanishHints('house'), isFalse);
      expect(DictionaryDatabaseProvider.hasSpanishHints('the cat sleeps'), isFalse);
    });
  });
}