import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The store rating, asked only after the app has just done something for the
/// person: a day of the plan marked done, a plate finished, a weigh-in saved.
/// Never at launch, never on a timer, at most once every 90 days and three
/// times ever, and the flag is written before the sheet is asked for, so a
/// crash cannot turn it into a loop.
class ReviewPrompt {
  ReviewPrompt._();

  static const String _lastKey = 'review_last_at';
  static const String _countKey = 'review_count';
  static const int maxAsks = 3;
  static const Duration window = Duration(days: 90);

  static Future<void> maybeAsk({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = prefs.getInt(_countKey) ?? 0;
      if (count >= maxAsks) return;
      final last = prefs.getInt(_lastKey) ?? 0;
      final at = now ?? DateTime.now();
      if (last != 0 && at.difference(DateTime.fromMillisecondsSinceEpoch(last)) < window) {
        return;
      }
      await prefs.setInt(_countKey, count + 1);
      await prefs.setInt(_lastKey, at.millisecondsSinceEpoch);
      final review = InAppReview.instance;
      if (!await review.isAvailable().timeout(const Duration(seconds: 3))) return;
      await review.requestReview().timeout(const Duration(seconds: 3));
    } catch (e) {
      // A rating that cannot be shown is not an error the person needs to see.
      debugPrint('Review: skipped $e');
    }
  }
}
