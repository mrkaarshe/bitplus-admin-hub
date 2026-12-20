import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/constants/colors.dart';
import '../../utils/constants/image_strings.dart';
import '../../utils/constants/sizes.dart';
import '../../utils/helpers.dart';
import 'status_budge.dart';

class TransactionCard extends StatelessWidget {
  final BitTransactionModel transaction;
  const TransactionCard({required this.transaction, super.key});

  @override
  Widget build(BuildContext context) {
    return Ink(
        padding: EdgeInsets.only(left: 14, right: 14, bottom: 10, top: 10),
        decoration: BoxDecoration(
          color: Get.isDarkMode ? BColors.dark : BColors.white,
          borderRadius: BorderRadius.circular(BSizes.borderRadiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  margin: EdgeInsets.only(left: 0, right: 10),
                  width: 60,
                  height: 40,
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8)),
                  child: transaction.toExchange == "USD"
                      ? Image.asset(BImages.usdLogo)
                      : Image.asset(BImages.usdtLogo),
                ),
                //     SizedBox(height: 10),
                //   Container(margin: EdgeInsets.only(left: 0,right: 10),width: 50,height: 40,
                // padding: EdgeInsets.all(4),
                // decoration: BoxDecoration(color: Colors.grey[200],borderRadius: BorderRadius.circular(8)),

                // child:transaction.toExchange=="USD"? Image.asset(BImages.usdLogo):Image.asset(BImages.usdtLogo),),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(transaction.fromExchange,
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w500)),
                    Text("  ->"),
                    SizedBox(width: 10),
                    Text(
                      transaction.toExchange,
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      transaction.name.toString(),
                      style:
                          TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
                      maxLines: null, // Allows unlimited lines
                      softWrap: true, // Enables text wrapping
                    ),
                  ],
                ),
              ],
            ),
            Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Helper().formatCurrency(transaction.balance.toString()),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2), // Spacing
                StatusBadge(status: transaction.exchangeStatus),
                SizedBox(height: 2),
                Text(
                  Helper().formatDateTime(transaction.modified).split('--')[0],
                  style: TextStyle(fontSize: 12),
                ),
                Text(
                  Helper().formatDateTime(transaction.modified).split('--')[1],
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        ));
  }
}
