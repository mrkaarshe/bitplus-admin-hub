import 'package:bitplus/app/data/langauge_model.dart';
import 'package:bitplus/utils/translation/languages.dart';
import 'package:get/get.dart';

class StartUpPageController extends GetxController {
  final List<LanguageModel> languages = AppLanguages.all;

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
