import 'package:flutter_test/flutter_test.dart';
import 'package:nica_dict_flutter/data/download/download_service.dart';
import 'package:nica_dict_flutter/data/models.dart';

void main() {
  group('SearchDirection.resolveLangs', () {
    test('auto prefers English unless Spanish hints', () {
      expect(SearchDirection.auto.resolveLangs(false), ['en', 'es']);
      expect(SearchDirection.auto.resolveLangs(true), ['es', 'en']);
    });

    test('enEs and esEn are single-language', () {
      expect(SearchDirection.enEs.resolveLangs(false), ['en']);
      expect(SearchDirection.esEn.resolveLangs(true), ['es']);
    });
  });

  group('DictionaryPackage', () {
    test('labels and file names', () {
      expect(DictionaryPackage.core.label, 'Básico');
      expect(DictionaryPackage.core.fileName, 'dictionary_core.db');
      expect(DictionaryPackage.full.label, 'Completo');
      expect(DictionaryPackage.full.fileName, 'dictionary_full.db');
    });
  });

  group('formatBytes', () {
    test('megabytes', () {
      expect(formatBytes(1024 * 1024), '1 MB');
      expect(formatBytes(500 * 1024 * 1024), '500 MB');
    });

    test('gigabytes', () {
      expect(formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
    });
  });
}