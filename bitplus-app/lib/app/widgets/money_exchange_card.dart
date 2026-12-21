import 'package:bitplus/app/modules/bit_exchange/controllers/bit_exchange_controller.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

class ExchangeMoneyCard extends StatelessWidget {
  final bool isEnabled;
  const ExchangeMoneyCard({super.key, required this.isEnabled});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BitExchangeController>(
      builder: (bitExchangeController) {
        return Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(BSizes.borderRadiusMd),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.transparent
                    : Colors.grey.withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'exchange_money_easily_key'.tr,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w400),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  buildCurrencyInputField(
                      bitExchangeController, true), // From currency
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: IconButton(
                      onPressed: () =>
                          bitExchangeController.swapExchangeTypes(),
                      icon: const Icon(Iconsax.convert4),
                    ),
                  ),
                  buildCurrencyInputField(
                      bitExchangeController, false), // To currency (Disabled)
                ],
              ),
              const SizedBox(height: 10),
              const Divider(),
              if (bitExchangeController.exchangeJson["amount"] > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('sending_key'.tr),
                        Text('service_fee_key'.tr),
                        Text("total_key".tr),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(Helper().formatCurrency(
                            bitExchangeController.exchangeJson["amount"])),
                        Text("${bitExchangeController.exchangeJson["rate"]}"),
                        Text(Helper().formatCurrency(
                            bitExchangeController.exchangeJson["balance"])),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  /// **Reusable function for building currency input fields**
  Widget buildCurrencyInputField(
      BitExchangeController controller, bool isFrom) {
    String key = isFrom ? "from_exchange" : "to_exchange";
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isFrom ? "from_key".tr : "to_key".tr,
              style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextFormField(
            keyboardType: TextInputType.number,
            controller: !isFrom
                ? TextEditingController(
                    text: Helper()
                        .formatCurrency(controller.exchangeJson["balance"])
                        .toString())
                : controller.amountController,
            style: !isFrom ? TextStyle(color: Get.theme.hintColor) : null,
            enabled: isFrom, // Disable the "to_exchange" field
            onChanged: isFrom
                ? (value) {
                    // Parse user input and update the controller
                    double amount = double.tryParse(value) ?? 0.0;
                    controller.exchangeJson["amount"] = amount;
                    controller.calculateExchangeAmount(); // Recalculate balance
                  }
                : null, // No need for onChanged in "to_exchange"
            decoration: InputDecoration(
              prefixIcon: Padding(
                padding: const EdgeInsets.all(8.0),
                child: controller.exchangeJson[key] == "USD"
                    ? Image.asset(BImages.usdLogo, width: 20)
                    : Image.asset(BImages.usdtLogo, width: 20),
              ),
              label: Text(controller.exchangeJson[key]),
              hintText: isFrom
                  ? "0.0"
                  : controller.exchangeJson["balance"].toString(),
            ),
          ),
        ],
      ),
    );
  }
}
