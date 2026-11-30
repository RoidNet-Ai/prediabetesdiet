import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/iap_config.dart';

/// RevenueCat wrapper. When no SDK keys are injected the service stays
/// unconfigured, offerings return null and purchases return false, so the
/// app behaves as the free build until keys are added.
class ProService {
  ProService._();

  static bool _ready = false;
  static bool get isReady => _ready;

  static Future<void> init() async {
    if (!IAPConfig.isConfigured) return;
    try {
      final key =
          Platform.isIOS ? IAPConfig.rcIosKey : IAPConfig.rcAndroidKey;
      if (key.isEmpty) return;
      await Purchases.configure(PurchasesConfiguration(key));
      _ready = true;
      final info = await Purchases.getCustomerInfo();
      await _cachePro(info.entitlements.active
          .containsKey(IAPConfig.entitlement));
    } catch (e) {
      debugPrint('ProService init failed: $e');
    }
  }

  static Future<bool> isPro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(IAPConfig.premiumStatusKey) ?? false;
  }

  static Future<void> _cachePro(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(IAPConfig.premiumStatusKey, value);
  }

  static Future<Offering?> offering() async {
    if (!_ready) return null;
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> purchase(Package p) async {
    if (!_ready) return false;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(p));
      final pro = result.customerInfo.entitlements.active
          .containsKey(IAPConfig.entitlement);
      await _cachePro(pro);
      return pro;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> restore() async {
    if (!_ready) return false;
    try {
      final info = await Purchases.restorePurchases();
      final pro =
          info.entitlements.active.containsKey(IAPConfig.entitlement);
      await _cachePro(pro);
      return pro;
    } catch (_) {
      return false;
    }
  }
}
