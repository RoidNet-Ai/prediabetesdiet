import 'package:flutter_test/flutter_test.dart';
import 'package:prediabetesdiet/core/notifications.dart';

/// The daily reminder's arithmetic, without a phone.
void main() {
  test('a time later today is today', () {
    final now = DateTime(2027, 1, 2, 7, 30);
    expect(ReminderService.nextOccurrence(now, 8, 0), DateTime(2027, 1, 2, 8, 0));
  });

  test('a time already passed is tomorrow, never a minute ago', () {
    final now = DateTime(2027, 1, 2, 9, 15);
    expect(ReminderService.nextOccurrence(now, 8, 0), DateTime(2027, 1, 3, 8, 0));
  });

  test('the exact minute still counts as not yet', () {
    final now = DateTime(2027, 1, 2, 8, 0);
    expect(ReminderService.nextOccurrence(now, 8, 0), DateTime(2027, 1, 3, 8, 0));
  });
}
