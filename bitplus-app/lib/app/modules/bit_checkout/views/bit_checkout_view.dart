import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/widgets/payment_gateway_tile.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/bit_checkout_controller.dart';

class BitCheckoutView extends GetView<BitCheckoutController> {
  const BitCheckoutView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<BitCheckoutController>(builder: (bitCheckoutController) {
      return Scaffold(
        appBar: AppBar(
          title: Text("checkout_key".tr),
          leading: IconButton(
              onPressed: () {
                Get.back();
              },
              icon: Icon(
                Icons.arrow_back,
                color: Theme.of(context).colorScheme.onSurface,
              )),
          actions: [
            IconButton(
              onPressed: () async {
                // await bitExchangeController.getPaymentGateways();
              },
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Padding(
          padding: EdgeInsets.all(BSizes.defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('selected_payment_key'.tr,
                    style: TextStyle(fontWeight: FontWeight.w500)),
                PaymentGatewayTile(
                    payment: bitCheckoutController.selectedPaymentGateway,
                    isSelected: true,
                    onTap: () => payNow(bitCheckoutController),
                    amount: bitCheckoutController.createdBitTransaction.amount),
              ]),
              // : Column(children: [
              //     Column(children: [
              //       TextFormField(
              //           keyboardType: TextInputType.multiline,
              //           maxLines: null,
              //           readOnly: true,
              //           controller: TextEditingController(
              //               text: controller.bitPlusConfig!.usdtToken),
              //           onChanged: (v) => {
              //                 bitCheckoutController
              //                     .createdBitTransaction.toNumber = v,
              //                 bitCheckoutController.update(),
              //               },
              //           decoration: InputDecoration(
              //               fillColor: Get.isDarkMode
              //                   ? BColors.dark
              //                   : BColors.white,
              //               filled: true,
              //               hintText: controller.bitPlusConfig!.usdtToken,
              //               label: Text("Our USDT Token"),
              //               suffixIcon: Padding(
              //                 padding: const EdgeInsets.all(8.0),
              //                 child: IconButton(
              //                     onPressed: () async {
              //                       print("dasdas");
              //                       await Clipboard.setData(ClipboardData(
              //                           text: controller
              //                               .bitPlusConfig!.usdtToken));
              //                     },
              //                     icon: Icon(Icons.copy)),
              //               ))),
              //     ]),
              //   ]),

              Spacer(),
              Text("this_is_where_you_send_your_money_from_key".tr,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400)),
              SizedBox(height: 16),
              TextFormField(
                keyboardType: TextInputType.multiline,
                readOnly:
                    bitCheckoutController.createdBitTransaction.exchangeStatus !=
                        "Pending",
                maxLines: null,
                controller: bitCheckoutController.fromNumberController,
                decoration: InputDecoration(
                  fillColor: Theme.of(context).cardColor,
                  filled: true,
                  hintText:
                      bitCheckoutController.createdBitTransaction.fromNumber,
                  label: Text(
                      "From :@name".trParams({
                    "name": bitCheckoutController.createdBitTransaction.fromName
                  })),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: bitCheckoutController
                                .createdBitTransaction.fromExchange ==
                            "USD"
                        ? Image.asset(BImages.usdLogo, width: 20)
                        : Image.asset(BImages.usdtLogo, width: 20),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Text(
                "once_you_have_sent_the_money_just_confirm_the_payment_by_clicking_the_bellow_button_key"
                    .tr,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400),
              ),
              SizedBox(height: 50),

              // Dynamically Generated Bottom Buttons
              buildBottomButtons(bitCheckoutController),
            ],
          ),
        ),
      );
    });
  }

  /// Opens the dialer with the payment code, or copies what is needed to pay.
  Future<void> payNow(BitCheckoutController c) async {
    final gateway = c.selectedPaymentGateway;
    final amount = c.createdBitTransaction.amount;
    if (gateway.canDial(amount)) {
      final code = Uri.encodeComponent(gateway.instructions(amount));
      await launchUrl(Uri.parse("tel:$code"));
      return;
    }
    await Clipboard.setData(ClipboardData(text: gateway.number));
    showSuccess("Copied @number. Send exactly @amount @currency.".trParams({
      "number": gateway.number,
      "amount": PaymentGatewayModel.formatAmount(amount),
      "currency": gateway.paymentType,
    }));
  }

  Future<void> callSupport() async {
    final number = controller.bitPlusConfig?.contactNumber ?? "";
    if (number.isEmpty) {
      showError("The support number is not available right now.");
      return;
    }
    await launchUrl(Uri.parse("tel:$number"));
  }

  Widget buildBottomButtons(BitCheckoutController bitCheckoutController) {
    String status = bitCheckoutController.createdBitTransaction.exchangeStatus;

    if (status == "Pending") {
      return confirmAndPayButton(bitCheckoutController);
    } else if (status == "Awaiting Payment") {
      return iPaidButton(bitCheckoutController);
    } else if (status == "Payment Verification") {
      return Row(
        children: [
          Expanded(child: paymentVerificationButton()),
          SizedBox(width: 10),
          callSupportButton(),
        ],
      );
    } else if (status == "Processing") {
      return disabledButton("Processing...");
    } else if (status == "Completed") {
      return disabledButton("Completed");
    } else if (status == "Failed" || status == "Canceled") {
      return retryButton(bitCheckoutController);
    } else if (status == "Refunded") {
      return disabledButton("Refunded");
    } else if (status == "Disputed") {
      return contactSupportButton();
    } else if (status == "Blocked") {
      return disabledButton("Blocked");
    }

    return SizedBox(); // Return empty if no condition matches
  }

  Widget confirmAndPayButton(BitCheckoutController controller) {
    return ElevatedButton(
      onPressed: controller.confirmBitTransactionIsLoading
          ? null
          : () async {
              await controller.confirmBitTransaction();
            },
      style: buttonStyle(Colors.green),
      child: controller.confirmBitTransactionIsLoading
          ? loadingIndicator()
          : buttonContent(Icons.payment, "Confirm & Pay"),
    );
  }

  Widget iPaidButton(BitCheckoutController controller) {
    return ElevatedButton(
      onPressed: () async {
        await controller.confirmBitTransaction();
      },
      style: buttonStyle(Colors.orange),
      child: buttonContent(Icons.check_circle, "I Paid"),
    );
  }

  Widget paymentVerificationButton() {
    return ElevatedButton(
      onPressed: null, // Disabled button (team is verifying)
      style: buttonStyle(Colors.blueGrey),
      child: buttonContent(Icons.verified, "Payment Verification"),
    );
  }

  Widget callSupportButton() {
    return ElevatedButton(
      onPressed: callSupport,
      style: buttonStyle(Colors.blue),
      child: Icon(Icons.call, size: 24, color: Colors.white),
    );
  }

  Widget retryButton(BitCheckoutController controller) {
    return ElevatedButton(
      onPressed: () async {
        Get.offAllNamed(Routes.APP);
      },
      style: buttonStyle(Colors.red),
      child: buttonContent(Icons.refresh, "Try Again"),
    );
  }

  Widget contactSupportButton() {
    return ElevatedButton(
      onPressed: callSupport,
      style: buttonStyle(Colors.purple),
      child: buttonContent(Icons.support_agent, "Contact Support"),
    );
  }

  Widget disabledButton(String text) {
    return ElevatedButton(
      onPressed: null, // Disabled button
      style: buttonStyle(Colors.grey),
      child: buttonContent(Icons.block, text),
    );
  }

  // Button Styles
  ButtonStyle buttonStyle(Color color) {
    return ElevatedButton.styleFrom(
      backgroundColor: color,
      disabledBackgroundColor: color.withOpacity(0.5),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  // Button Content with Icon and Text
  Widget buttonContent(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 24, color: Colors.white),
        SizedBox(width: 10),
        Text(text.tr,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
      ],
    );
  }

  // Loading Indicator
  Widget loadingIndicator() {
    return const SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
    );
  }
}
