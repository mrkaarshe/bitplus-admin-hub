import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:bitplus/app/modules/bit_exchange/views/bit_exchange_view.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/widgets/custom_app_bar_widget.dart';
import 'package:bitplus/app/widgets/exchange_status_card.dart';
import 'package:bitplus/app/widgets/status_budge.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../widgets/transaction_card.dart';
import '../controllers/bit_transaction_controller.dart';

// ignore: must_be_immutable
class BitTransactionView extends GetView<BitTransactionController> {
  BitTransactionView({super.key});
  BitTransactionController bt = Get.put(BitTransactionController());

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BitTransactionController>(builder: (controller) {
      return Scaffold(
        appBar: CustomAppBar(actions: [
          IconButton(
            onPressed: () {
              Get.toNamed(Routes.BIT_NOTIFCATION);
            },
            icon: Icon(Iconsax.notification, size: BSizes.iconMd),
          ),
        ]),
        body: Container(
          padding: EdgeInsets.all(BSizes.defaultSpace),
          child: RefreshIndicator(
            onRefresh: () async {
              await controller.getMyTransaction();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Helper().formatCurrency(controller.totalCompletedBalance),
                      style:
                          TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                    ),
                    InkWell(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor:
                              Theme.of(context).scaffoldBackgroundColor,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          builder: (context) => DraggableScrollableSheet(
                            initialChildSize: 0.95,
                            minChildSize: 0.5,
                            maxChildSize: 0.95,
                            expand: false,
                            builder: (context, scrollController) {
                              return BitExchangeView();
                            },
                          ),
                        );
                      },
                      child: Ink(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(Icons.add, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                Text("Total Successful Exchanges".tr),
                SizedBox(height: 10),

                // Status Filter Row
                Row(children: [
                  Expanded(
                    child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ...controller.status.map((ss) => Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 10),
                                  child: InkWell(
                                    onTap: () {
                                      controller.filterTransaction(ss);
                                    },
                                    child: ExchangeStatusCard(
                                        selected:
                                            ss == controller.selectedStatus,
                                        status: ss),
                                  ),
                                ))
                          ],
                        )),
                  ),
                ]),
                SizedBox(height: 10),

                // Transaction List
                Expanded(
                  child: controller.isLoading
                      ? Center(
                          child:
                              CircularProgressIndicator()) // Show loading indicator
                      : controller.filtredTransactions.isEmpty
                          ? Center(
                              child: Text(
                                (controller.error ?? "No transactions found").tr,
                                style: TextStyle(fontSize: 16),
                              ),
                            )
                          : ListView.builder(
                              itemCount: controller.filtredTransactions.length,
                              itemBuilder: (context, index) {
                                final transaction =
                                    controller.filtredTransactions[index];

                                return Padding(
                                  padding: EdgeInsets.symmetric(vertical: 6),
                                  child: InkWell(
                                    onTap: () {
                                      showBitTransactionDetail(
                                          context, transaction);
                                    },
                                    child: TransactionCard(
                                        transaction: transaction),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

Widget loadingIndicator() {
  return const SizedBox(
    width: 24,
    height: 24,
    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
  );
}

Widget callSupportButton() {
  return ElevatedButton(
    onPressed: () {
      // Add call support functionality here
    },
    style: buttonStyle(Colors.blue),
    child: Icon(Icons.call, size: 24, color: Colors.white),
  );
}

Widget paymentVerificationButton() {
  return ElevatedButton(
    onPressed: null, // Disabled button (team is verifying)
    style: buttonStyle(Colors.blueGrey),
    child: buttonContent(Icons.verified, "Payment Verification"),
  );
}

Widget buttonContent(IconData icon, String text) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 24, color: Colors.white),
      SizedBox(width: 10),
      Text(text.tr,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
    ],
  );
}

ButtonStyle buttonStyle(Color color) {
  return ElevatedButton.styleFrom(
    backgroundColor: color,
    disabledBackgroundColor: color.withOpacity(0.5),
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );
}

void showBitTransactionDetail(
    BuildContext context, BitTransactionModel transaction) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              /// Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "transaction_details_key".tr,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              /// Transaction Info
              SizedBox(height: 10),
              _buildDetailRow("${"Transaction ID".tr}  :  ", transaction.name),
              _buildDetailRow("Status".tr, transaction.exchangeStatus,
                  isStatus: true),
              Divider(),

              /// Sender & Receiver Info
              _buildSectionTitle("From".tr),
              _buildDetailRow("${"Name".tr}       :  ", transaction.fromName),
              _buildDetailRow("${"Number".tr}   :  ", transaction.fromNumber),
              _buildDetailRow("${"Network".tr}   : ", transaction.fromNetwork ?? "-"),
              Divider(),

              _buildSectionTitle("To".tr),
              _buildDetailRow("${"Name".tr}       :  ", transaction.toName),
              _buildDetailRow("${"Number".tr}   :  ", transaction.toNumber),
              _buildDetailRow("${"Network".tr}   : ", transaction.toNetwork ?? "-"),
              Divider(),

              /// Transaction Amounts
              _buildSectionTitle("Amount Details".tr),
              buildDetailRowAmount(
                  "Amount".tr, Helper().formatCurrency(transaction.amount)),
              buildDetailRowAmount(
                  "Service Fee".tr, "% ${transaction.rate.toStringAsFixed(2)}"),
              buildDetailRowAmount(
                  "Balance".tr, "\$${transaction.balance.toStringAsFixed(2)}"),
              Divider(),

              /// Action Button
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  // Implement any action if needed
                  Get.offNamed(Routes.BIT_CHECKOUT, arguments: transaction);
                },
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 50, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text("transaction_details_key".tr,
                    style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// **Reusable Row for Displaying Details**
Widget _buildDetailRow(String label, String value, {bool isStatus = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        isStatus
            ? StatusBadge(
                status: value,
              )
            : Expanded(
                child: Text(value,
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w400)),
              ),
      ],
    ),
  );
}

Widget buildDetailRowAmount(String label, String value,
    {bool isStatus = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        isStatus
            ? StatusBadge(
                status: value,
              )
            : Text(value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400)),
      ],
    ),
  );
}

/// **Reusable Section Title**
Widget _buildSectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Text(
      title,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );
}

/// **Status Badge Styling**
