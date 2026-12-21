import 'package:bitplus/app/modules/splash/views/on_boarding_page.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnBoardingView extends StatefulWidget {
  const OnBoardingView({super.key});

  @override
  State<OnBoardingView> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<OnBoardingView> {
  final storage = GetStorage();
  int currentPageIndex = 0;
  void updatePageIndicator(index) => currentPageIndex = index;
  void skipPage() {
    currentPageIndex = 2;
    pageController.jumpToPage(2);
  }

  void dotNavigationClick(index) {
    currentPageIndex == index;
    pageController.jumpToPage(index);
  }

  void nextPage() async {
    // If its the last index then goto Login Screen.
    // Here you can define your LocalStorage to set OnBoarding bool isFirstTime = false.
    // So, that where ever app launches, app will check if isFirstTime = true, show onBoarding else show Login or Dashboard.
    if (currentPageIndex == 2) {
      await storage.write('onBoardingSeen', true);

      Get.offNamed(Routes.START_UP_PAGE);
    } else {
      int page = currentPageIndex + 1;
      // You can also use .animateToPage() Give duration and Curve
      pageController.jumpToPage(page);
    }
  }

  final pageController = PageController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: pageController,
              onPageChanged: updatePageIndicator,
              children: [
                OnBoardingPage(
                    image: BImages.onBoardingImage1,
                    title: "Exchange Instantly".tr,
                    subTitle:
                        "Convert USD to USDT and vice versa in seconds with real-time rates and zero hassle.".tr),
                OnBoardingPage(
                    image: BImages.onBoardingImage4,
                    title: "Secure & Reliable".tr,
                    subTitle:
                        "Your funds and data are protected with top-notch security protocols and encryption.".tr),
                OnBoardingPage(
                    image: BImages.onBoardingImage3,
                    title: "Built for Somalia".tr,
                    subTitle:
                        "Fast, easy, and local. BitPlus is made for crypto users across Somalia and beyond.".tr),
              ],
            ),
          ),
          Container(
            margin: EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.all(BSizes.defaultSpace),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SmoothPageIndicator(
                    count: 3,
                    controller: pageController,
                    onDotClicked: dotNavigationClick,
                    effect: ExpandingDotsEffect(
                        activeDotColor:
                            Theme.of(context).colorScheme.primary,
                        dotHeight: 6),
                  ),
                  ElevatedButton(
                    onPressed: () => nextPage(),
                    style: ElevatedButton.styleFrom(
                        shape: const CircleBorder(),
                        backgroundColor: BColors.primary),
                    child: const Icon(Icons.arrow_forward_ios,
                        color: Colors.white),
                  ),
                ]),
          ),

          /// Dot Navigation SmoothPageIndicator
        ],
      ),
    );
  }
}
