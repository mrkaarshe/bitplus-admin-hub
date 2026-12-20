import 'package:bitplus/app/data/bit_blus_config_model.dart';
import 'package:bitplus/app/data/langauge_model.dart';
import 'package:bitplus/app/data/user_profile.dart';
import 'package:bitplus/app/modules/bit_exchange/controllers/bit_exchange_controller.dart';
import 'package:bitplus/app/modules/profile/views/update_profile.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:bitplus/app/services/auth_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProfileController extends GetxController {
  final List<LanguageModel> languages = [
    LanguageModel("English", "en", const Locale('en', 'US'), "🇬🇧"),
    LanguageModel("Somali", "so", const Locale('en', 'SO'), "🇸🇴"),
    LanguageModel("Arabic", "ar", const Locale('ar', 'AR'), "🇸🇦"),
  ];
  UserProfile? currentUser;
  final formKey = GlobalKey<FormState>();
  BitPlusConfigModel? bitPlusConfig;
  bool profileIsLoading = true;
  bool saveProfileIsLoading = false;
  Map<String, dynamic> profileDataJSON = {};

  Future<void> reloadUserProfile() async {
    currentUser = AuthService().savedUser();
    profileIsLoading = currentUser == null;
    update();
    try {
      currentUser = await AuthService().loadUser();
      profileIsLoading = false;
    } catch (e) {
      debugPrint("Loading profile: $e"); // keep the saved profile
    }
    update();
  }

  Future<void> getBitPlusConfigDetail() async {
    try {
      bitPlusConfig = await ApiService().getConfig();
      update();
    } catch (e) {
      debugPrint("Loading app settings: $e");
    }
  }

  void logout() async {
    showDialog(
      barrierDismissible: false,
      context: Get.context!,
      builder: (BuildContext context) {
        return Center(
          child: Container(
            padding: const EdgeInsets.all(16.0), // Adjust padding as needed
            decoration: BoxDecoration(
              color: Colors.white, // Set the background color
              borderRadius: BorderRadius.circular(8.0), // Add rounded corners
            ),
            child: const CircularProgressIndicator(
              color: Colors.blue,
            ),
          ),
        );
      },
    );
    await AuthService().signOut();
    Get.offAllNamed(Routes.START_UP_PAGE);
  }

  Future updateUserProfile() async {
    try {
      saveProfileIsLoading = true;
      update();
      await AuthService().updateProfile(profileDataJSON);
      Get.offAllNamed(Routes.APP);
    } catch (e) {
      showError(e);
    } finally {
      saveProfileIsLoading = false;
      update();
    }
  }

  bool get _needsPaymentDetails =>
      (currentUser?.evcNumber == null && currentUser?.edahabNumber == null) ||
      currentUser?.usdtToken == null;

  
  void onInit() {
    super.onInit();
    currentUser = AuthService().savedUser();
    profileIsLoading = currentUser == null;
  }

  
  void onReady() async {
    super.onReady();
    await getBitPlusConfigDetail();
    await reloadUserProfile();
    if (isClosed || currentUser == null) return;

    profileDataJSON = {
      "usdt_token": currentUser?.usdtToken,
      "edahab_number": currentUser?.edahabNumber,
      "evc_number": currentUser?.evcNumber,
    };
    Get.find<BitExchangeController>().applyDefaults();
    AuthService().registerPushToken();

    if (_needsPaymentDetails) {
      showModalBottomSheet(
        context: Get.context!,
        isScrollControlled: true,
        backgroundColor: Theme.of(Get.context!).scaffoldBackgroundColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.95,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => const UpdateProfileView(),
        ),
      );
    }
  }
}
