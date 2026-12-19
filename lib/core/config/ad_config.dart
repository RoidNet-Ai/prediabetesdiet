import 'package:flutter/foundation.dart';

/// AdMob configuration. Debug/profile builds use Google's official test unit
/// ids. Release builds read real unit ids from dart-define; when a release id
/// is empty, no ad is shown for that format.
///   --dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-xxx/yyy
///   --dart-define=ADMOB_BANNER_IOS=ca-app-pub-xxx/yyy
class AdConfig {
  AdConfig._();

  static const String _bannerAndroidRelease =
      String.fromEnvironment('ADMOB_BANNER_ANDROID', defaultValue: '');
  static const String _bannerIosRelease =
      String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: '');

  static bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get bannerAdUnitId => kReleaseMode
      ? (_isIos ? _bannerIosRelease : _bannerAndroidRelease)
      : (_bannerIosTest);

  static bool get hasBanner => bannerAdUnitId.isNotEmpty;

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'PG';

  /// True only when a real unit id is configured for this build.
  /// No test id is ever used as a fallback: without a real unit the app
  /// shows no ads at all.
  static bool get isConfigured => _bannerAndroidRelease.isNotEmpty || _bannerIosRelease.isNotEmpty;
}
