import 'package:get/get.dart';

import '../controllers/bit_checkout_controller.dart';

class BitCheckoutBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BitCheckoutController>(
      () => BitCheckoutController(),
    );
  }
}
