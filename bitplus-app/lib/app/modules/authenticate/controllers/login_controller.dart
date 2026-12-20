import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/services/auth_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoginController extends GetxController {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  Map<String, dynamic> loginBodyJson = {};
  bool authenticateIsLoading = false;
  bool checkingUser = false;
  bool passwordIsHidden = true;
  bool? userExists;

  void hidePassword() {
    passwordIsHidden = !passwordIsHidden;
    update();
  }

  // Check if user exists
  Future<void> checkUserExists(String phoneNumber) async {
    try {
      userExists = await AuthService().userExists(phoneNumber);
    } catch (e) {
      userExists = null;
    }
    update();
  }

  Future<void> login() async {
    authenticateIsLoading = true;
    update();
    try {
      await AuthService().login(
          phone: loginBodyJson["usr"] ?? '', pin: loginBodyJson["pwd"] ?? '');
      Get.offAllNamed(Routes.APP);
    } catch (e) {
      showError(e, title: "authentication_error_key".tr);
    } finally {
      authenticateIsLoading = false;
      update();
    }
  }
}
