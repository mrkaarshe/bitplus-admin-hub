import 'package:get/get.dart';

import '../controllers/bit_exchange_controller.dart';

class BitExchangeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BitExchangeController>(
      () => BitExchangeController(),
    );
  }
}
