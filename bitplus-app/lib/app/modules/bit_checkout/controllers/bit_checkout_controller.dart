import 'package:bitplus/app/data/bit_blus_config_model.dart';
import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/modules/bit_transaction/controllers/bit_transaction_controller.dart';
import 'package:bitplus/app/modules/profile/controllers/profile_controller.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BitCheckoutController extends GetxController {
  BitPlusConfigModel? get bitPlusConfig =>
      Get.find<ProfileController>().bitPlusConfig;

  BitTransactionModel createdBitTransaction =
      Get.arguments as BitTransactionModel;
  PaymentGatewayModel get selectedPaymentGateway =>
      createdBitTransaction.gateway;

  late final fromNumberController =
      TextEditingController(text: createdBitTransaction.fromNumber);
  bool confirmBitTransactionIsLoading = false;

  /// The customer has sent the money: ask staff to verify it.
  Future<void> confirmBitTransaction() async {
    confirmBitTransactionIsLoading = true;
    update();
    try {
      createdBitTransaction = await ApiService().confirmPayment(
          createdBitTransaction.id, fromNumberController.text);
      Get.put(BitTransactionController()).getMyTransaction();
    } catch (e) {
      showError(e);
    } finally {
      confirmBitTransactionIsLoading = false;
      update();
    }
  }

  @override
  void onClose() {
    fromNumberController.dispose();
    super.onClose();
  }
}
