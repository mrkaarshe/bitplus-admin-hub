import 'package:get/get.dart';

import '../controllers/start_up_page_controller.dart';

class StartUpPageBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<StartUpPageController>(
      () => StartUpPageController(),
    );
  }
}
