import 'package:flutter_test/flutter_test.dart';
import 'package:nica_dict_flutter/data/models.dart';
import 'package:nica_dict_flutter/data/user_data_repository.dart';

void main() {
  const dayMs = 24 * 60 * 60 * 1000;
  final now = DateTime.utc(2026, 1, 1).millisecondsSinceEpoch;

  FlashcardProgress card({
    double easeFactor = 2.5,
    int intervalDays = 0,
    int repetitions = 0,
  }) {
    return FlashcardProgress(
      itemId: 'fav:1',
      sourceType: 'favorite',
      easeFactor: easeFactor,
      intervalDays: intervalDays,
      repetitions: repetitions,
    );
  }

  group('applySm2', () {
    test('quality below 3 resets the card to tomorrow', () {
      final next = UserDataRepository.applySm2(card(repetitions: 3, intervalDays: 10), 2, now);
      expect(next.repetitions, 0);
      expect(next.intervalDays, 1);
      expect(next.easeFactor, closeTo(2.3, 1e-9));
      expect(next.nextReviewAt, now + dayMs);
    });

    test('ease factor never drops below 1.3', () {
      final next = UserDataRepository.applySm2(card(easeFactor: 1.35), 0, now);
      expect(next.easeFactor, 1.3);
    });

    test('quality 5 raises ease and starts the 1-day interval', () {
      final next = UserDataRepository.applySm2(card(), 5, now);
      expect(next.easeFactor, closeTo(2.6, 1e-9));
      expect(next.repetitions, 1);
      expect(next.intervalDays, 1);
      expect(next.nextReviewAt, now + dayMs);
    });

    test('second success schedules 3 days', () {
      final next = UserDataRepository.applySm2(card(repetitions: 1, intervalDays: 1), 4, now);
      expect(next.repetitions, 2);
      expect(next.intervalDays, 3);
      expect(next.nextReviewAt, now + 3 * dayMs);
    });

    test('later successes multiply interval by ease', () {
      final next = UserDataRepository.applySm2(card(repetitions: 2, intervalDays: 3), 4, now);
      expect(next.repetitions, 3);
      expect(next.intervalDays, (3 * next.easeFactor).round());
      expect(next.nextReviewAt, now + next.intervalDays * dayMs);
    });

    test('quality is clamped into 0..5', () {
      final high = UserDataRepository.applySm2(card(), 99, now);
      final five = UserDataRepository.applySm2(card(), 5, now);
      final low = UserDataRepository.applySm2(card(), -7, now);
      final zero = UserDataRepository.applySm2(card(), 0, now);
      expect(high.easeFactor, five.easeFactor);
      expect(low.easeFactor, zero.easeFactor);
    });
  });
}