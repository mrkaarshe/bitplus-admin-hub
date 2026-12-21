import 'package:animated_notch_bottom_bar/animated_notch_bottom_bar/animated_notch_bottom_bar.dart';
import 'package:bitplus/app/data/page_route_model.dart';
import 'package:bitplus/app/modules/bit_transaction/bindings/bit_transaction_binding.dart';
import 'package:bitplus/app/modules/bit_transaction/views/bit_transaction_view.dart';
import 'package:bitplus/app/modules/dashboard/bindings/dashboard_binding.dart';
import 'package:bitplus/app/modules/dashboard/views/dashboard_view.dart';
import 'package:bitplus/app/modules/profile/bindings/profile_binding.dart';
import 'package:bitplus/app/modules/profile/views/profile_view.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import 'app/modules/bottom_navigation/controllers/bottom_navigation_controller.dart';

// ignore: must_be_immutable
class App extends GetView<BottomNavigationController> {
  App({Key? key}) : super(key: key);

  final List<PageRouteModal> screens = [
    PageRouteModal(route: DashboardView(), bindings: DashboardBinding()),
    PageRouteModal(route: BitTransactionView(), bindings: BitTransactionBinding()),
    PageRouteModal(route: ProfileView(), bindings: ProfileBinding()),
  ];

  getScreen(idx) {
    var page = screens[idx];
    if (page.bindings != null) {
      page.bindings!.dependencies();
    }
    return page.route;
  }

  @override
  Widget build(BuildContext context) {
    //  () controller == null )
    return WillPopScope(
      onWillPop: () async {
        if (controller.currentPageIndex == 0) {
          return true;
        }
        controller.changeSelectedPage(0);
        return false;
      },
      child: Scaffold(
        body: GetBuilder<BottomNavigationController>(
          id: 'pagesBuilder-1',
          builder: (controller) => getScreen(
            controller.currentPageIndex,
          ),
        ),
        bottomNavigationBar: GetBuilder<BottomNavigationController>(
          id: 'pagesBuilder-1',
          builder: (controller) {
            return  AnimatedNotchBottomBar(
              notchBottomBarController: controller.notchController,
              
              elevation: 0,
              color: Theme.of(context).cardColor,
              notchColor: Theme.of(context).brightness == Brightness.dark
                  ? BColors.darkField
                  : BColors.white,
              itemLabelStyle: TextStyle(
                  fontSize: 12, color: Theme.of(context).colorScheme.onSurface),
              onTap: (index) => controller.changeSelectedPage(index),

              bottomBarItems: [
                BottomBarItem(
                  inActiveItem: const Icon(Iconsax.rulerpen),
                  activeItem: const Icon(Iconsax.rulerpen, color: BColors.primary),
                  itemLabel: 'dashboard_key'.tr,
                ),
                BottomBarItem(
                  inActiveItem: const Icon(Iconsax.trade),
                  activeItem: const Icon(Iconsax.trade, color: BColors.primary),
                  itemLabel: 'Transactions'.tr,
                ),
                BottomBarItem(
                  inActiveItem: const Icon(Iconsax.profile_circle),
                  activeItem: const Icon(Iconsax.profile_circle, color: BColors.primary),
                  itemLabel: 'profile_key'.tr,
                ),
              ], 
              kIconSize: 22,
              kBottomRadius: 20,
              
            );
          },
        ),
      ),
    );
  }
}
