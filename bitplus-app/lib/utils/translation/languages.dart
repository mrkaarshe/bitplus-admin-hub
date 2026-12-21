import 'dart:ui';

import 'package:bitplus/app/data/langauge_model.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// The languages of the app. Each locale must have a map in TranslationFile.
class AppLanguages {
  AppLanguages._();

  static const _storageKey = 'languageCode';

  static final List<LanguageModel> all = [
    LanguageModel("English", "en", const Locale('en', 'US'), "🇬🇧"),
    LanguageModel("Soomaali", "so", const Locale('so', 'SO'), "🇸🇴"),
    LanguageModel("العربية", "ar", const Locale('ar', 'SA'), "🇸🇦"),
  ];

  static Locale get savedLocale {
    final code = GetStorage().read(_storageKey);
    return all.firstWhere((l) => l.code == code, orElse: () => all.first).locale;
  }

  /// Changes the language and remembers it for the next start.
  static void select(LanguageModel language) {
    GetStorage().write(_storageKey, language.code);
    Get.updateLocale(language.locale);
  }
}
