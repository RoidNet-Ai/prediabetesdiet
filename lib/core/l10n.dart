/// Every user-facing line, in two tables. Arabic is written as Arabic, not as
/// English word order with Arabic words; a missing key falls back to English
/// and a test fails when the two tables disagree about a key.
library;

/// Digits in every language: Arabic-Indic digits are never drawn, whatever the
/// locale or the keyboard produced.
const List<String> arabicIndicDigits = [
  '\u0660','\u0661','\u0662','\u0663','\u0664','\u0665','\u0666','\u0667','\u0668','\u0669',
];

String latinDigits(String text) {
  if (text.isEmpty) return text;
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    final idx = arabicIndicDigits.indexOf(char);
    if (idx >= 0) {
      buffer.write('$idx');
    } else if (char == '\u066B') {
      buffer.write('.');
    } else if (char == '\u066C') {
      buffer.write(',');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

final RegExp _numberRun = RegExp(r'\d+(?:[.,:/-]\d+)+');

String bidiNumbers(String text) {
  if (text.isEmpty) return text;
  return text.replaceAllMapped(_numberRun, (m) => '\u2066${m[0]}\u2069');
}

String bidiIsolated(String text) {
  if (text.isEmpty) return text;
  return '\u2068$text\u2069';
}

/// One language's table, with the fallback that makes a missing line loud in a
/// test and quiet on a screen.
class L {
  const L(this.code, this._map);
  final String code;
  final Map<String, String> _map;

  String t(String key, [Map<String, String> args = const {}]) {
    var value = _map[key] ?? baseStrings['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return d(value);
  }

  String? find(String key) {
    final value = _map[key] ?? baseStrings['en']![key];
    return value == null ? null : d(value);
  }

  /// A counted noun in the form its count asks for. Arabic has four; English
  /// uses one and many.
  String tn(String key, int n, [Map<String, String>? args]) {
    final v = n.abs();
    final form = v == 0
        ? 'zero'
        : !isArabic
            ? (v == 1 ? 'one' : 'many')
            : (v == 1 ? 'one' : (v == 2 ? 'two' : (v <= 10 ? 'few' : 'many')));
    final forms = <String>[form, if (form != 'few') 'few', if (form != 'many') 'many'];
    String? picked;
    for (final f in forms) {
      final hit = _map['$key.$f'] ?? baseStrings[code]?['$key.$f'] ?? baseStrings['en']?['$key.$f'];
      if (hit != null) {
        picked = hit;
        break;
      }
    }
    var text = (picked ?? _map[key] ?? baseStrings['en']![key] ?? key).replaceAll('{n}', '$v');
    if (args != null) args.forEach((k, value) => text = text.replaceAll('{$k}', value));
    return d(text);
  }

  String d(String value) {
    final latin = latinDigits(value);
    return code == 'ar' ? bidiNumbers(latin) : latin;
  }

  bool get isArabic => code == 'ar';
}

const Map<String, Map<String, String>> baseStrings = {
  'en': {
    "tabToday": "Today",
    "tabPlate": "Plate",
    "tabPlan": "Plan",
    "tabTable": "Index",
    "tabLog": "Log",
    "tabSettings": "Settings",
    "cancel": "Cancel",
    "save": "Save",
    "delete": "Delete",
    "edit": "Edit",
    "close": "Close",
    "next": "Next",
    "back": "Back",
    "ok": "OK",
    "add": "Add",
    "remove": "Remove",
    "search": "Search",
    "all": "All",
    "today": "Today",
    "day": "Day",
    "week": "Week",
    "minutes": "minutes",
    "kg": "kg",
    "g": "g",
    "adLabel": "Ad",
    "adSponsored": "Sponsored",
    "none": "None",
    "dismiss": "Dismiss",
    "exitHint": "Press back again to exit",
    "introSkip": "Skip",
    "introNext": "Next",
    "introStart": "Start",
    "intro1Title": "Half your plate is vegetables",
    "intro1Body": "The plate method needs no counting: half vegetables, a quarter carbohydrate food, a quarter protein. That is the whole rule.",
    "intro2Title": "28 days already planned",
    "intro2Body": "Every day has a breakfast, a lunch and a dinner, and the shopping list is built from them, so one trip covers a week.",
    "intro3Title": "A log you can edit and delete",
    "intro3Body": "Record your weight and your activity minutes, then change or delete any line. Nothing leaves your phone.",
    "plateHowTitle": "How the plate works",
    "plateHowBody": "Tap foods to fill three parts: half vegetables, a quarter carbohydrate, a quarter protein. The app shows the glycemic index of the carbohydrate you chose.",
    "gotIt": "Got it",
    "howItWorks": "How it works",
    "plateKicker": "Build today's plate",
    "plateTitle": "The plate",
    "plateVeg": "Vegetables",
    "plateCarb": "Carbohydrate",
    "plateProtein": "Protein",
    "plateHalf": "Half the plate",
    "plateQuarter": "A quarter",
    "plateReset": "Clear the plate",
    "plateBalanced": "Balanced plate",
    "plateNotBalanced": "Not balanced yet",
    "plateTipVeg": "Add vegetables first: they should cover half the plate.",
    "plateTipCarb": "Add one carbohydrate food.",
    "plateTipPro": "Add one protein food.",
    "plateTopGi": "Highest index on the plate: {gi}",
    "plateNoGi": "No index for the carbohydrate chosen",
    "plateCount": "{n} foods on the plate",
    "plateCountOne": "1 food on the plate",
    "planTitle": "28-day plan",
    "planKicker": "Every day, three meals",
    "planBreakfast": "Breakfast",
    "planLunch": "Lunch",
    "planDinner": "Dinner",
    "planPrev": "Previous day",
    "planNext": "Next day",
    "planMarkDone": "Mark this day done",
    "planDone": "Done",
    "planShopping": "Shopping list",
    "planShoppingWeek": "Week {n} shopping list",
    "planGiNote": "Every carbohydrate in the plan has an index of 55 or less.",
    "planDayLabel": "Day {n}",
    "planDoneCount": "{n} of 28 days done",
    "tableTitle": "Glycemic index",
    "tableKicker": "80 foods",
    "tableSearch": "Search a food",
    "tableLow": "Low 55 or less",
    "tableMedium": "Medium 56 to 69",
    "tableHigh": "High 70 or more",
    "tableGi": "Index",
    "tableLoad": "Load",
    "tableServing": "Serving",
    "tableEmpty": "No food matches that search.",
    "tableNote": "The index ranks how fast a food's carbohydrate arrives; the load also counts how much of it arrives. Values from the table Harvard Health publishes.",
    "logTitle": "Weight and activity",
    "logKicker": "Your own record",
    "logAdd": "Add an entry",
    "logEdit": "Edit entry",
    "logWeight": "Weight",
    "logActivity": "Activity",
    "logDate": "Date",
    "logEmpty": "No entries yet. Add your first weigh-in or a walk.",
    "logDeleteTitle": "Delete this entry?",
    "logDeleteBody": "This line will be removed: {line}. Nothing else changes.",
    "logChange": "Change since the first entry",
    "logTarget": "Target range: 5% to 7% of your starting weight",
    "logWeek": "Minutes in the last 7 days",
    "logWeekGoal": "of the 150 minutes a week the programme recommends",
    "logRewardedTitle": "Log more entries",
    "logRewardedBody": "Watch a short ad to add 10 more entries to the log.",
    "logRewardedWatch": "Watch and add 10",
    "logRewardedEarned": "10 entries added.",
    "logRewardedNone": "No ad was available. Try again later.",
    "logLimitTitle": "The free log is full",
    "logLimitBody": "Pro keeps every entry and removes the ads, or watch a short ad to add 10 more.",
    "logWeightUnit": "kg",
    "logMinutesUnit": "min",
    "logPro": "Pro",
    "entriesLeft.one": "1 entry left in the free log",
    "entriesLeft.two": "2 entries left in the free log",
    "entriesLeft.few": "{n} entries left in the free log",
    "entriesLeft.many": "{n} entries left in the free log",
    "entriesLeft.zero": "The free log is full",
    "guideTitle": "Guide",
    "guideKicker": "13 short sections",
    "guideOpen": "Read",
    "guideSource": "Source",
    "guideOwn": "This app",
    "todayKicker": "Today",
    "todayTitle": "Today",
    "todayPlate": "Today's plate",
    "todayPlateBody": "Build it in a minute: half vegetables, a quarter carbohydrate, a quarter protein.",
    "todayPlan": "Today's plan",
    "todayPlanBody": "Day {n}: three meals, already chosen.",
    "todayLog": "Your progress",
    "todayNoWeight": "No weight recorded yet",
    "todayWeight": "Last weight",
    "todayChange": "Change",
    "todayMinutes": "Minutes this week",
    "todayGuide": "Read the guide",
    "todayGuideBody": "13 sections: what prediabetes is, the plate, carbs, tests and more.",
    "todayDisclaimer": "General information, not medical advice. Ask your doctor before changing your diet or your medicine.",
    "language": "Language",
    "languageSystem": "System",
    "reminder": "Daily reminder",
    "reminderBody": "One reminder a day to build your plate and log your day.",
    "reminderTime": "Time",
    "reminderDenied": "Notifications are off for this app. Turn them on in your phone settings.",
    "proTitle": "Pro",
    "proBody": "Pro removes every ad and keeps your log without a limit.",
    "proActive": "Pro is active",
    "unlockPro": "See Pro",
    "restorePurchases": "Restore purchases",
    "privacyTitle": "Privacy",
    "privacyBody": "Everything you record stays on this phone. No account, no server, nothing uploaded.",
    "termsTitle": "Terms",
    "dataTitle": "Your data",
    "clearData": "Delete all log entries",
    "clearDataBody": "This removes every entry in your log. It cannot be undone.",
    "clearDone": "Deleted.",
    "contactTitle": "Contact",
    "contactWhatsapp": "WhatsApp",
    "contactEmail": "Email support",
    "rateApp": "Rate the app",
    "aboutTitle": "About",
    "version": "Version",
    "packageLabel": "Package",
    "medicalTitle": "Medical notice",
    "medicalBody": "This app is general education. It does not diagnose, treat or promise any result, and it does not replace your doctor or dietitian. If you have symptoms or your numbers change, see a specialist.",
    "ourApps": "Our other apps",
    "proBenefit1": "Every ad removed",
    "proBenefit2": "A log with no limit",
    "proBenefit3": "Every plan, index and guide section",
    "proRestore": "Restore purchases",
    "notNow": "Not now",
    "proThanks": "Pro is on. Thank you.",
    "proUnavailable": "The store is not reachable right now. Try again in a moment.",
    "proCta": "Continue",
    "offerKicker": "One-time launch price",
    "offerBody": "The first year for {price}. It renews at the standard yearly price after that, and you can cancel any time.",
    "offerDecline": "No thanks",
    "trialDays": "Free for {n} days",
    "trialDisclosureYear": "Then {price} a year. It renews automatically unless you cancel at least 24 hours before it ends. Manage or cancel it in your store account.",
    "trialDisclosureMonth": "Then {price} a month. It renews automatically unless you cancel at least 24 hours before it ends. Manage or cancel it in your store account.",
    "noTrial": "No free trial",
    "proofPricesTitle": "Store products are not live yet",
    "proofPricesBody": "The prices appear here as soon as the products are approved in the store.",
    "perYear": "a year",
    "perMonth": "a month",
    "perWeek": "a week",
    "oneTime": "once",
    "exampleTitle": "Example, not your log.",
    "exampleBody": "Nothing here is saved as yours.",
    "exampleClear": "Clear",
  },
  'ar': {
    "tabToday": "اليوم",
    "tabPlate": "الطبق",
    "tabPlan": "الخطة",
    "tabTable": "المؤشر",
    "tabLog": "السجل",
    "tabSettings": "الإعدادات",
    "cancel": "إلغاء",
    "save": "حفظ",
    "delete": "حذف",
    "edit": "تعديل",
    "close": "إغلاق",
    "next": "التالي",
    "back": "رجوع",
    "ok": "حسنًا",
    "add": "إضافة",
    "remove": "إزالة",
    "search": "بحث",
    "all": "الكل",
    "today": "اليوم",
    "day": "يوم",
    "week": "أسبوع",
    "minutes": "دقيقة",
    "kg": "كجم",
    "g": "غ",
    "adLabel": "إعلان",
    "adSponsored": "إعلان مموّل",
    "none": "لا شيء",
    "dismiss": "إغلاق",
    "exitHint": "اضغط مرة ثانية للخروج",
    "introSkip": "تخطٍ",
    "introNext": "التالي",
    "introStart": "ابدأ",
    "intro1Title": "نصف طبقك خضار",
    "intro1Body": "طريقة الطبق لا تحتاج حسابًا: نصف خضار، وربع نشويات، وربع بروتين. هذه هي القاعدة كلها.",
    "intro2Title": "28 يومًا جاهزة",
    "intro2Body": "كل يوم فيه فطور وغداء وعشاء، وقائمة التسوق مبنية منها، فيكفيك تسوق واحد للأسبوع.",
    "intro3Title": "سجل تعدّله وتحذفه",
    "intro3Body": "سجّل وزنك ودقائق نشاطك، ثم عدّل أي سطر أو احذفه. لا شيء يخرج من هاتفك.",
    "plateHowTitle": "كيف يعمل الطبق",
    "plateHowBody": "اضغط الأطعمة لتملأ ثلاثة أقسام: نصف خضار، وربع نشويات، وربع بروتين. ويعرض التطبيق مؤشر السكر للنشويات التي اخترتها.",
    "gotIt": "فهمت",
    "howItWorks": "كيف يعمل",
    "plateKicker": "رتّب طبق اليوم",
    "plateTitle": "الطبق",
    "plateVeg": "خضار",
    "plateCarb": "نشويات",
    "plateProtein": "بروتين",
    "plateHalf": "نصف الطبق",
    "plateQuarter": "ربع",
    "plateReset": "إفراغ الطبق",
    "plateBalanced": "طبق متوازن",
    "plateNotBalanced": "غير متوازن بعد",
    "plateTipVeg": "ابدأ بالخضار: يجب أن تغطي نصف الطبق.",
    "plateTipCarb": "أضف نوعًا واحدًا من النشويات.",
    "plateTipPro": "أضف نوعًا واحدًا من البروتين.",
    "plateTopGi": "أعلى مؤشر في الطبق: {gi}",
    "plateNoGi": "لا يوجد مؤشر للنشويات المختارة",
    "plateCount": "عدد الأطعمة في الطبق: {n}",
    "plateCountOne": "طعام واحد في الطبق",
    "planTitle": "خطة 28 يومًا",
    "planKicker": "كل يوم، ثلاث وجبات",
    "planBreakfast": "الفطور",
    "planLunch": "الغداء",
    "planDinner": "العشاء",
    "planPrev": "اليوم السابق",
    "planNext": "اليوم التالي",
    "planMarkDone": "أنهيت هذا اليوم",
    "planDone": "تم",
    "planShopping": "قائمة التسوق",
    "planShoppingWeek": "قائمة تسوق الأسبوع {n}",
    "planGiNote": "كل نشويات الخطة مؤشرها 55 أو أقل.",
    "planDayLabel": "اليوم {n}",
    "planDoneCount": "أنجزت {n} من 28 يومًا",
    "tableTitle": "مؤشر السكر",
    "tableKicker": "80 طعامًا",
    "tableSearch": "ابحث عن طعام",
    "tableLow": "منخفض 55 أو أقل",
    "tableMedium": "متوسط 56 إلى 69",
    "tableHigh": "مرتفع 70 أو أكثر",
    "tableGi": "المؤشر",
    "tableLoad": "الحمل",
    "tableServing": "الحصة",
    "tableEmpty": "لا يوجد طعام يطابق هذا البحث.",
    "tableNote": "المؤشر يرتب سرعة وصول سكر الطعام، والحمل يحسب كميته أيضًا. القيم من جدول هارفارد هيلث المنشور.",
    "logTitle": "الوزن والنشاط",
    "logKicker": "سجلك الخاص",
    "logAdd": "أضف سجلًا",
    "logEdit": "تعديل السجل",
    "logWeight": "الوزن",
    "logActivity": "النشاط",
    "logDate": "التاريخ",
    "logEmpty": "لا توجد سجلات بعد. أضف أول وزن أو مشية.",
    "logDeleteTitle": "حذف هذا السجل؟",
    "logDeleteBody": "سيُحذف هذا السطر: {line}. ولن يتغير غيره.",
    "logChange": "التغير من أول سجل",
    "logTarget": "النطاق المستهدف: من 5% إلى 7% من وزنك الأول",
    "logWeek": "الدقائق في آخر 7 أيام",
    "logWeekGoal": "من 150 دقيقة أسبوعيًا التي يوصي بها البرنامج",
    "logRewardedTitle": "سجّل المزيد",
    "logRewardedBody": "شاهد إعلانًا قصيرًا لتضيف 10 سجلات إلى السجل.",
    "logRewardedWatch": "شاهد وأضف 10",
    "logRewardedEarned": "أُضيفت 10 سجلات.",
    "logRewardedNone": "لا يوجد إعلان متاح الآن. جرّب لاحقًا.",
    "logLimitTitle": "السجل المجاني ممتلئ",
    "logLimitBody": "برو يحفظ كل السجلات ويزيل الإعلانات، أو شاهد إعلانًا قصيرًا لتضيف 10.",
    "logWeightUnit": "كجم",
    "logMinutesUnit": "دقيقة",
    "logPro": "برو",
    "entriesLeft.one": "بقي سجل واحد في السجل المجاني",
    "entriesLeft.two": "بقي سجلان في السجل المجاني",
    "entriesLeft.few": "بقيت {n} سجلات في السجل المجاني",
    "entriesLeft.many": "بقي {n} سجلًا في السجل المجاني",
    "entriesLeft.zero": "السجل المجاني ممتلئ",
    "guideTitle": "الدليل",
    "guideKicker": "13 قسمًا قصيرًا",
    "guideOpen": "اقرأ",
    "guideSource": "المصدر",
    "guideOwn": "هذا التطبيق",
    "todayKicker": "اليوم",
    "todayTitle": "اليوم",
    "todayPlate": "طبق اليوم",
    "todayPlateBody": "رتّبه في دقيقة: نصف خضار، وربع نشويات، وربع بروتين.",
    "todayPlan": "خطة اليوم",
    "todayPlanBody": "اليوم {n}: ثلاث وجبات جاهزة.",
    "todayLog": "تقدمك",
    "todayNoWeight": "لا يوجد وزن مسجل بعد",
    "todayWeight": "آخر وزن",
    "todayChange": "التغير",
    "todayMinutes": "دقائق هذا الأسبوع",
    "todayGuide": "اقرأ الدليل",
    "todayGuideBody": "13 قسمًا: ما هو ما قبل السكري، والطبق، والنشويات، والفحوص وغيرها.",
    "todayDisclaimer": "معلومات عامة وليست نصيحة طبية. استشر طبيبك قبل تغيير غذائك أو دوائك.",
    "language": "اللغة",
    "languageSystem": "لغة الجهاز",
    "reminder": "تذكير يومي",
    "reminderBody": "تذكير واحد في اليوم لترتيب طبقك وتسجيل يومك.",
    "reminderTime": "الوقت",
    "reminderDenied": "الإشعارات مغلقة لهذا التطبيق. شغّلها من إعدادات هاتفك.",
    "proTitle": "برو",
    "proBody": "برو يزيل كل الإعلانات ويحفظ سجلك بلا حد.",
    "proActive": "برو مفعّل",
    "unlockPro": "اعرض برو",
    "restorePurchases": "استعادة المشتريات",
    "privacyTitle": "الخصوصية",
    "privacyBody": "كل ما تسجله يبقى على هذا الهاتف. لا حساب ولا خادم ولا رفع لأي شيء.",
    "termsTitle": "الشروط",
    "dataTitle": "بياناتك",
    "clearData": "حذف كل السجلات",
    "clearDataBody": "سيُحذف كل سجل في دفترك، ولا يمكن التراجع.",
    "clearDone": "تم الحذف.",
    "contactTitle": "التواصل",
    "contactWhatsapp": "واتساب",
    "contactEmail": "بريد الدعم",
    "rateApp": "قيّم التطبيق",
    "aboutTitle": "عن التطبيق",
    "version": "الإصدار",
    "packageLabel": "الحزمة",
    "medicalTitle": "تنبيه طبي",
    "medicalBody": "هذا التطبيق تعليم عام. لا يشخّص ولا يعالج ولا يعد بأي نتيجة، ولا يغني عن طبيبك أو أخصائي التغذية. إن ظهرت أعراض أو تغيرت أرقامك فراجع مختصًا.",
    "ourApps": "تطبيقاتنا الأخرى",
    "proBenefit1": "إزالة كل الإعلانات",
    "proBenefit2": "سجل بلا حد",
    "proBenefit3": "كل خطة ومؤشر وقسم في الدليل",
    "proRestore": "استعادة المشتريات",
    "notNow": "ليس الآن",
    "proThanks": "تم تفعيل برو. شكرًا لك.",
    "proUnavailable": "المتجر غير متاح الآن. جرّب بعد قليل.",
    "proCta": "متابعة",
    "offerKicker": "سعر إطلاق لمرة واحدة",
    "offerBody": "السنة الأولى بـ {price}. يتجدد بعدها بالسعر السنوي المعتاد، ويمكنك الإلغاء في أي وقت.",
    "offerDecline": "لا شكرًا",
    "trialDays": "مجانًا {n} أيام",
    "trialDisclosureYear": "ثم {price} سنويًا. يتجدد تلقائيًا ما لم تُلغِ قبل 24 ساعة على الأقل من انتهائه. الإدارة أو الإلغاء من حساب المتجر.",
    "trialDisclosureMonth": "ثم {price} شهريًا. يتجدد تلقائيًا ما لم تُلغِ قبل 24 ساعة على الأقل من انتهائه. الإدارة أو الإلغاء من حساب المتجر.",
    "noTrial": "بلا تجربة مجانية",
    "proofPricesTitle": "منتجات المتجر غير متاحة بعد",
    "proofPricesBody": "تظهر الأسعار هنا بمجرد اعتماد المنتجات في المتجر.",
    "perYear": "سنويًا",
    "perMonth": "شهريًا",
    "perWeek": "أسبوعيًا",
    "oneTime": "مرة واحدة",
    "exampleTitle": "مثال وليس سجلك.",
    "exampleBody": "لا شيء هنا محفوظ باسمك.",
    "exampleClear": "إفراغ",
  },
};
