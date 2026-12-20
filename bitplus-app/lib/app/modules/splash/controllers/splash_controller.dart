import 'package:bitplus/app/modules/splash/views/on_boarding_view.dart';
import 'package:bitplus/app/services/api_client.dart';
import 'package:bitplus/app/services/auth_service.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../routes/app_pages.dart';

class SplashController extends GetxController {
  final storage = GetStorage();

  Future<void> delayAndGotoNextScreen() async {
    if (!AuthService().isSignedIn) {
      await Future.delayed(const Duration(seconds: 1));
      Get.offAllNamed(Routes.START_UP_PAGE);
      return;
    }
    try {
      await AuthService().loadUser();
    } on ApiException catch (e) {
      if (e.isUnauthorized) return; // ApiClient already opened the start page.
      // Offline: stay signed in and use the saved profile.
    }
    Get.offAllNamed(Routes.APP);
  }

  @override
  void onInit() async {
    super.onInit();
    if (storage.read('onBoardingSeen') ?? false) {
      await delayAndGotoNextScreen();
    } else {
      await Future.delayed(const Duration(seconds: 2));
      Get.off(() => OnBoardingView());
    }
  }
}
