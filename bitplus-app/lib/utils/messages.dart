import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Tells the customer that an action failed, and why.
void showError(Object error, {String title = 'Error'}) {
  Get.snackbar(title.tr, error.toString().tr,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
      backgroundColor: Colors.red.withOpacity(0.8));
}

void showSuccess(String message) {
  Get.snackbar("success_key".tr, message,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      backgroundColor: Colors.green.withOpacity(0.8));
}
