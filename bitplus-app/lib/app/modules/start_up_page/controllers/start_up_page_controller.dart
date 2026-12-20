import 'dart:ui';

import 'package:bitplus/app/data/langauge_model.dart';
import 'package:get/get.dart';

class StartUpPageController extends GetxController {
  final List<LanguageModel> languages = [
    LanguageModel("English", "en", const Locale('en', 'US'), "🇬🇧"),
    LanguageModel("Somali", "so", const Locale('so', 'SO'), "🇸🇴"),
    LanguageModel("Arabic", "ar", const Locale('ar', 'SA'), "🇸🇦"),
  ];

  final count = 0.obs;
  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
  }

  @override
  void onClose() {
    super.onClose();
  }

  void increment() => count.value++;
}
