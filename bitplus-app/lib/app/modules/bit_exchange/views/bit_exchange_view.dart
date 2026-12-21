import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/widgets/money_exchange_card.dart';
import 'package:bitplus/app/widgets/payment_gateway_tile.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:get/get.dart';

import '../controllers/bit_exchange_controller.dart';

class BitExchangeView extends GetView<BitExchangeController> {
  const BitExchangeView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<BitExchangeController>(builder: (bitExchangeController) {
      return Container(
        padding: EdgeInsets.only(
            left: BSizes.defaultSpace, right: BSizes.defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExchangeMoneyCard(isEnabled: true),

            SizedBox(height: 16),
            Text("this_is_where_we_send_your_money_back_key".tr,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400)),
            SizedBox(height: 10),
            TextFormField(
                keyboardType: TextInputType.multiline,
                maxLines: null,
                controller: TextEditingController(
                    text: bitExchangeController.exchangeJson["to_number"]),
                onChanged: (v) => {
                      bitExchangeController.exchangeJson["to_number"] = v,
                      bitExchangeController.update(),
                    },
                decoration: InputDecoration(
                    fillColor: Theme.of(context).cardColor,
                    filled: true,
                    hintText: bitExchangeController.exchangeJson["to_number"],
                    label: Text(
                        "To @name".trParams({
                      "name": "${bitExchangeController.exchangeJson["to_name"]}"
                    })),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child:
                          bitExchangeController.exchangeJson["to_exchange"] ==
                                  "USD"
                              ? Image.asset(BImages.usdLogo, width: 20)
                              : Image.asset(BImages.usdtLogo, width: 20),
                    ))),
            SizedBox(height: 10),
            Divider(),
            // Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            //   // Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            //   //   Text('payment_gateway_key'.tr),
            //   //   SizedBox(height: 4),
            //   //   Container(
            //   //     decoration: BoxDecoration(
            //   //         color: Get.isDarkMode ? BColors.black : BColors.white,
            //   //         borderRadius: BorderRadius.circular(6)),
            //   //     margin: EdgeInsets.all(0),
            //   //     padding:
            //   //         EdgeInsets.only(left: 4, right: 4, top: 4, bottom: 4),
            //   //     child: DropdownButton(
            //   //         value: bitExchangeController.selectedPaymentGateway,
            //   //         items: bitExchangeController.paymentGateways
            //   //             .map((payment) => DropdownMenuItem(
            //   //                   value: payment,
            //   //                   child: Row(
            //   //                     children: [
            //   //                       Container(
            //   //                         width: 40,
            //   //                         decoration: BoxDecoration(
            //   //                             image: DecorationImage(
            //   //                                 image:
            //   //                                     Image.asset(BImages.facebook)
            //   //                                         .image),
            //   //                             borderRadius:
            //   //                                 BorderRadius.circular(8)),
            //   //                       ),
            //   //                       SizedBox(width: 10),
            //   //                       Column(
            //   //                         crossAxisAlignment:
            //   //                             CrossAxisAlignment.start,
            //   //                         children: [
            //   //                           Text(
            //   //                             payment.number.toString(),
            //   //                             style: TextStyle(
            //   //                                 fontWeight: FontWeight.w500),
            //   //                           ),
            //   //                           Text(
            //   //                             payment.name.toString(),
            //   //                             style: TextStyle(
            //   //                                 fontWeight: FontWeight.w300),
            //   //                           ),
            //   //                         ],
            //   //                       ),
            //   //                     ],
            //   //                   ), // Adjust the child widget as needed
            //   //                 ))
            //   //             .toList(),
            //   //         onChanged: (e) => {
            //   //               bitExchangeController.selectedPaymentGateway = e!,
            //   //               bitExchangeController.update()
            //   //             }),
            //   //   )
            //   // ]),
            //   // Expanded(
            //   //   child: Column(
            //   //       crossAxisAlignment: CrossAxisAlignment.start,
            //   //       children: [
            //   //         Text('your_account_info_key'.tr),
            //   //         SizedBox(height: 4),
            //   //         TextFormField(
            //   //           initialValue: bitExchangeController.currentUser!.number,
            //   //           decoration: InputDecoration(
            //   //               fillColor: BColors.white,
            //   //               filled: true,
            //   //               label: Text(
            //   //                   bitExchangeController.currentUser!.fullName),
            //   //               prefixIcon: Icon(Iconsax.note_square),
            //   //               hintText:
            //   //                   bitExchangeController.currentUser!.number),
            //   //         )
            //   //       ]),
            //   // ),

            // ]),
            bitExchangeController.exchangeJson["balance"] <= 0
                ? Spacer()
                : Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('manual_payment_key'.tr),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final String selectedPaymentType =
                                  bitExchangeController
                                              .exchangeJson["from_exchange"] ==
                                          "USD"
                                      ? "USD"
                                      : "USDT";

                              final List<PaymentGatewayModel> filteredGateways =
                                  bitExchangeController.paymentGateways
                                      .where((p) =>
                                          p.paymentType == selectedPaymentType)
                                      .toList();

                              return ListView.builder(
                                itemCount: filteredGateways.length,
                                itemBuilder: (context, index) {
                                  final payment = filteredGateways[index];
                                  final bool isSelected = payment ==
                                      bitExchangeController
                                          .selectedPaymentGateway;

                                  return PaymentGatewayTile(
                                    payment: payment,
                                    isSelected: isSelected,
                                    onTap: () {
                                      bitExchangeController
                                          .selectedPaymentGateway = payment;
                                      bitExchangeController.update();
                                    },
                                    amount: bitExchangeController
                                        .exchangeJson['amount'],
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

            ElevatedButton(
              onPressed:
                  (bitExchangeController.creatingBitTransactionIsLoading ||
                          bitExchangeController.exchangeJson["balance"] <= 0)
                      ? null
                      : () async {
                          bitExchangeController.createBitTransaction();
                        },
              style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: BColors.primary.withOpacity(0.5)),
              child: bitExchangeController.creatingBitTransactionIsLoading
                  ? CircularProgressIndicator(color: Colors.white)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.payment,
                            size: 24, color: Colors.white),
                        const SizedBox(
                            width: 10), // Adds spacing between icon & text
                        Text(
                          "create_bit_transaction_key".tr,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white),
                        ),
                      ],
                    ),
            ),
            SizedBox(height: 10)
          ],
        ),
      );
    });
  }
}
