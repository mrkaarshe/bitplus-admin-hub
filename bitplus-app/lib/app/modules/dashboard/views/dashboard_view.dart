import 'package:bitplus/app/modules/bit_exchange/views/bit_exchange_view.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/widgets/custom_app_bar_widget.dart';
import 'package:bitplus/app/widgets/money_exchange_card.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/helpers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardController>(builder: (controller) {
      return Scaffold(
        appBar: CustomAppBar(
          actions: [
            IconButton(
              onPressed: () {
                Get.toNamed(Routes.BIT_NOTIFCATION);
              },
              icon: Icon(Iconsax.notification, size: BSizes.iconMd),
            ),
            SizedBox(width: 4),
          ],
        ),
        body: Container(
          padding: EdgeInsets.all(BSizes.defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true, // Allows full screen height
                    backgroundColor: Theme.of(context)
                        .scaffoldBackgroundColor, // Keep original background
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20)), // Keep original shape
                    ),
                    builder: (context) => DraggableScrollableSheet(
                      initialChildSize: 0.95, // Adjust as needed
                      minChildSize: 0.5,
                      maxChildSize: 0.95, // Prevent full-screen overlap
                      expand: false,
                      builder: (context, scrollController) {
                        return BitExchangeView();
                      },
                    ),
                  );
                },
                child: ExchangeMoneyCard(isEnabled: false),
              ),
              SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Top Crypto Currencies".tr,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  IconButton(
                      onPressed: () async {
                        await controller.getTopCryptoCurrencies();
                      },
                      icon: Icon(Icons.refresh))
                ],
              ),
              controller.isLoading
                  ? Center(child: CircularProgressIndicator())
                  : Expanded(
                      child: ListView.builder(
                          itemCount: controller.topCurrencies.length,
                          itemBuilder: (context, index) {
                            if (controller.topCurrencies.isEmpty) {
                              return Center(child: Text('No data available'.tr));
                            } else {
                              return Container(
                                margin: EdgeInsets.only(bottom: 8),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  onTap: () {},
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.transparent,
                                    backgroundImage: CachedNetworkImageProvider(
                                        controller.topCurrencies[index].image),
                                    radius: 24,
                                  ),
                                  title: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        controller.topCurrencies[index].name,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        Helper().formatCurrency(
                                          controller
                                              .topCurrencies[index].currentPrice
                                              .toStringAsFixed(2),
                                        ),
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14),
                                      ),
                                    ],
                                  ),
                                  subtitle: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        controller.topCurrencies[index].symbol
                                            .toUpperCase(),
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Theme.of(context).hintColor),
                                      ),
                                      Text(
                                        "${controller.topCurrencies[index].priceChangePercentage24H.toStringAsFixed(2)}%",
                                        style: TextStyle(
                                          color: controller.topCurrencies[index]
                                                      .priceChangePercentage24H >=
                                                  0
                                              ? Colors.green[600]
                                              : Colors.red[400],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                          }),
                    )
            ],
          ),
        ),
      );
    });
  }
}
