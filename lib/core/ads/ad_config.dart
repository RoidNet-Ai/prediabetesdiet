import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The AdMob identifiers this app is wired to.
///
/// This app has no AdMob record yet: creating an AdMob app is not available
/// through the AdMob API (the create endpoint answers 404), so the app id and
/// the five units are the owner's three minutes in the AdMob console. Until
/// they arrive, real ids are injected at build time (`--dart-define=ADMOB_*`)
/// and every placement stays off when they are absent: no build can look wired
/// and serve nothing, and no test ad can reach a store bundle.
///
/// [proofMode] is the one exception, and it is explicit: a proof build may use
/// Google's public test units so the five placements can be seen on a release
/// APK before the app has an AdMob record. The Android build refuses to put the
/// test publisher into an app bundle at all, so this cannot reach a store.
class AdConfig {
  AdConfig._();

  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static const bool proofMode = bool.fromEnvironment('ADMOB_PROOF');

  /// Every request is non-personalised: the listing declares no tracking and
  /// there is no ATT prompt, so a default request would be a personalised one.
  static const AdRequest nonPersonalized = AdRequest(nonPersonalizedAds: true);

  /// Capture builds run with ads off: a store screenshot may not carry an ad.
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  static const String _androidAppId = String.fromEnvironment('ADMOB_APP_ID_ANDROID');
  static const String _iosAppId = String.fromEnvironment('ADMOB_APP_ID_IOS');
  static const String _androidBanner = String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _iosBanner = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _androidInterstitial = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _iosInterstitial = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _androidAppOpen = String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _iosAppOpen = String.fromEnvironment('ADMOB_APP_OPEN_IOS');
  static const String _androidNative = String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _iosNative = String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _androidRewarded = String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _iosRewarded = String.fromEnvironment('ADMOB_REWARDED_IOS');

  static const String _proofBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String _proofBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _proofInterstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const String _proofInterstitialIos = 'ca-app-pub-3940256099942544/4411468910';
  static const String _proofAppOpenAndroid = 'ca-app-pub-3940256099942544/9257395921';
  static const String _proofAppOpenIos = 'ca-app-pub-3940256099942544/5575463023';
  static const String _proofNativeAndroid = 'ca-app-pub-3940256099942544/2247696110';
  static const String _proofNativeIos = 'ca-app-pub-3940256099942544/3986624511';
  static const String _proofRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const String _proofRewardedIos = 'ca-app-pub-3940256099942544/1712485313';
  static const String _proofAppId = 'ca-app-pub-3940256099942544~3347511713';

  static String _unit(String real, String proof) =>
      real.isNotEmpty ? real : (proofMode ? proof : '');

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => _unit(isIos ? _iosAppId : _androidAppId, _proofAppId);
  static String get bannerUnitId =>
      _unit(isIos ? _iosBanner : _androidBanner, isIos ? _proofBannerIos : _proofBannerAndroid);
  static String get interstitialUnitId => _unit(
      isIos ? _iosInterstitial : _androidInterstitial,
      isIos ? _proofInterstitialIos : _proofInterstitialAndroid);
  static String get appOpenUnitId =>
      _unit(isIos ? _iosAppOpen : _androidAppOpen, isIos ? _proofAppOpenIos : _proofAppOpenAndroid);
  static String get nativeUnitId =>
      _unit(isIos ? _iosNative : _androidNative, isIos ? _proofNativeIos : _proofNativeAndroid);
  static String get rewardedUnitId => _unit(
      isIos ? _iosRewarded : _androidRewarded,
      isIos ? _proofRewardedIos : _proofRewardedAndroid);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(testPublisher));

  static bool get isConfigured =>
      !captureMode && isUsable(appId) && isUsable(bannerUnitId);

  static bool placementOn(String unitId) =>
      !captureMode && isUsable(appId) && isUsable(unitId);
}
