import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/services/auth_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignUpController extends GetxController {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  Map<String, dynamic> singUpData = {};
  bool isLoading = false;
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

  /// Creates the account; the new customer is signed in right away.
  Future<void> register() async {
    isLoading = true;
    update();
    try {
      await AuthService().register(
          phone: singUpData["usr"] ?? '',
          pin: singUpData["pwd"] ?? '',
          fullName: singUpData["full_name"] ?? '');
      Get.offAllNamed(Routes.APP);
      showSuccess("account_created_successfully_key".tr);
    } catch (e) {
      showError(e, title: "registration_failed_key".tr);
    } finally {
      isLoading = false;
      update();
    }
  }
}
