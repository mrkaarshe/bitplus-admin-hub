import 'package:get/get.dart';

import '../controllers/bit_transaction_controller.dart';

class BitTransactionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BitTransactionController>(
      () => BitTransactionController(),
    );
  }
}
