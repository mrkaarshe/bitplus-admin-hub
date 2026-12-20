import 'package:bitplus/app/modules/bit_exchange/controllers/bit_exchange_controller.dart';
import 'package:bitplus/app/modules/profile/controllers/profile_controller.dart';
import 'package:get/get.dart';

import '../controllers/bottom_navigation_controller.dart';

class BottomNavigationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BottomNavigationController>(
      () => BottomNavigationController(),
    );
     Get.put<ProfileController>(
      ProfileController(),
    );
         Get.put<BitExchangeController>(
      BitExchangeController(),
    );
  }
}
