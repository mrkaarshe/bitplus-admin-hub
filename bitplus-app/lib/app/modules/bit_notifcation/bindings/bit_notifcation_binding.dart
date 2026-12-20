import 'package:get/get.dart';

import '../controllers/bit_notifcation_controller.dart';

class BitNotifcationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BitNotifcationController>(
      () => BitNotifcationController(),
    );
  }
}
