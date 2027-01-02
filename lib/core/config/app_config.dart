/// This app's identity, palette and free allowance.
///
/// The same engine runs every app in the family; what makes this one the
/// prediabetes app is this file, its strings table and its content assets.
/// Nothing user-facing is hardcoded anywhere else.
class AppConfig {
  AppConfig._();

  static const String packageName = 'com.roidnet.prediabetesdiet';
  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');

  static const String appNameEn = 'Prediabetes Diet Plate Plan';
  static const String appNameAr = 'حمية ما قبل السكري: طبقك ووجباتك';

  static const String developerName = 'RoidNet';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';

  /// The Arabic UI's one contact route: a WhatsApp chat, number in config only,
  /// never drawn as text.
  static const String whatsappNumber = '+963933025098';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  /// The Arabic message a WhatsApp tap opens: the owner's development enquiry.
  static String get whatsappUrl {
    final message =
        'السلام عليكم، أنا قادم من تطبيق ($appNameAr) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}';
  }

  static String get supportEmailUrl =>
      'mailto:$supportEmail?subject=${Uri.encodeComponent('$appNameEn support')}';

  /// Free entries in the log before Pro (or a rewarded unlock) is needed.
  static const int freeLogLimit = 30;

  /// Extra entries one rewarded view adds, for this session and the next.
  static const int rewardedEntries = 10;

  /// Days in the meal plan. The asset carries exactly this many; a test fails
  /// when the two disagree, so the number on the screen is never a guess.
  static const int planDays = 28;

  /// Palette. Warm green for the plate, terracotta for the accent, a paper that
  /// reads as a printed chart rather than a hospital screen.
  static const String palettePaper = '#F5F7F1';
  static const String paletteInk = '#14211A';
  static const String palettePrimary = '#1F6B4F';
  static const String paletteAccent = '#BF6318';

  static const String motif = 'plate';
  static const String signatureIcon = 'plate';
}
