import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

import '../controllers/splash_controller.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(builder: (controller) {
      return Stack(
        children: [
          Container(
            // child: Image.asset(BImages.splashScreenImage),
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(BImages.splashScreenImage),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      );
      // return Scaffold(
      //   backgroundColor: BColors.primary,
      //   body: Center(
      //       child: Container(
      //     padding: EdgeInsets.all(10),
      //     decoration: BoxDecoration(
      //       borderRadius: BorderRadius.circular(10),
      //       color: BColors.dark.withOpacity(0.5),
      //     ),
      //     child: Image.asset(
      //       BImages.logo,
      //       width: 250,
      //       fit: BoxFit.cover,
      //     ),
      //   )),
      // );
    });
  }
}
