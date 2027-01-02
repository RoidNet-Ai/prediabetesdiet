import 'package:flutter/foundation.dart';

/// What this app sells, and the trial each product carries.
///
/// The plan comes from what the category actually charges (docs/competitor-
/// study.md): a yearly subscription with a week of trial is the market's
/// default, a monthly with three days is the cheap way in, a weekly without a
/// trial is for someone who wants one week, and a lifetime unlocks the app for
/// good. The launch price is a real product, not a discount drawn on a screen:
/// a lower first year, sold once, on its own offering.
///
/// Product ids follow the fleet's naming (`pro_<period>`) and must be identical
/// in Google Play, the App Store and RevenueCat. None of them is created from
/// here: creating or changing a product, a price, a region or a trial is the
/// owner's step, and docs/products-proposal.md is the sheet he acts on.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';

  /// The launch price lives in its own offering, so the wall shows the standard
  /// price first and this one only after the wall is closed.
  static const String welcomeOfferingId = 'welcome';

  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';

  /// The launch price: the same entitlement, one lower first year.
  static const String launchOffer = 'pro_yearly_intro';

  /// Order on the wall: the two subscriptions that carry a trial first, then
  /// the plain ones.
  static const List<String> productIds = [yearly, monthly, weekly, lifetime];

  /// Trial length per product, in days, exactly as the store must be configured
  /// (Google Play base plan offer, Apple introductory offer). Zero means the
  /// product has no trial, and the wall then says so instead of implying one.
  static const Map<String, int> trialDays = {
    yearly: 7,
    monthly: 3,
    weekly: 0,
    lifetime: 0,
    launchOffer: 7,
  };

  /// True only in a build explicitly marked as a proof. It carries no price: a
  /// proof build shows the shape of the wall and says why, because a figure the
  /// store does not charge is not a price.
  static const bool proofBuild =
      bool.fromEnvironment('PROOF_BUILD') && !kReleaseMode;

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');

  static String get revenueCatApiKeyAndroid => _androidDefine.trim();
  static String get revenueCatApiKeyIos => _iosDefine.trim();

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;

  /// Which trial a package carries, from its store identifier. The store may
  /// prefix or suffix the id (a base plan on Play, a bundle prefix on Apple), so
  /// the match is by the id the app itself asked for.
  static int trialDaysFor(String storeIdentifier) {
    for (final entry in trialDays.entries) {
      final id = entry.key;
      if (storeIdentifier == id ||
          storeIdentifier.startsWith('$id:') ||
          storeIdentifier.endsWith('.$id')) {
        return entry.value;
      }
    }
    return 0;
  }
}
