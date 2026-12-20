import 'package:animated_notch_bottom_bar/animated_notch_bottom_bar/animated_notch_bottom_bar.dart';
import 'package:get/get.dart';

class BottomNavigationController extends GetxController {
  late final NotchBottomBarController notchController;

  int currentPageIndex = Get.arguments == null ? 0 : Get.arguments as int;

  final count = 0.obs;
  void changeSelectedPage(idx) {
    if (currentPageIndex != idx) {
      currentPageIndex = idx;
      update(['pagesBuilder-1']);
      update();
    }
  }

  @override
  void onInit() {
    super.onInit();
    notchController = NotchBottomBarController(index: currentPageIndex);
    // changeSelectedPage(currentPageIndex);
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
