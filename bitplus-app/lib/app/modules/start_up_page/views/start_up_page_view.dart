import 'package:bitplus/app/data/langauge_model.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:bitplus/utils/translation/languages.dart';
import 'package:get/get.dart';
import '../controllers/start_up_page_controller.dart';

class StartUpPageView extends GetView<StartUpPageController> {
  const StartUpPageView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<StartUpPageController>(builder: (controller) {
      return Scaffold(
        body: Stack(
          children: [
            // Background Image
            Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(Theme.of(context).brightness == Brightness.dark
                      ? BImages.onBoardingImage1
                      : BImages.onBoardingImage2),
                  fit: BoxFit.cover,
                ),
              ),
            ),

            // Overlay
            Container(
              color:
                  Colors.black.withOpacity(0.7), // dark overlay for readability
            ),

            // Main Content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(BSizes.defaultSpace),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(height: 20),
                    // Logo or App Name
                    Text(
                      "BitPlus,\nExchange",
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: Colors.white,
                        textBaseline: TextBaseline.alphabetic,
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.start,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Safe, Fast & Trusted Crypto Exchange".tr,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    Divider(),

                    const Spacer(),

                    // Buttons
                    ElevatedButton(
                      onPressed: () {
                        Get.toNamed(Routes.LOGIN);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text("login_key".tr),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        Get.toNamed(Routes.SIGN_UP);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text("sign_up_key".tr),
                    ),
                    const SizedBox(height: 40),
                    // Language & Theme Switch (placeholder)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Language Selector (can use GetX to update)
                        DropdownButtonHideUnderline(
                          child: DropdownButton<LanguageModel>(
                            dropdownColor: Colors.black87,
                            value: controller.languages.firstWhere(
                                (lang) =>
                                    lang.locale.languageCode ==
                                    Get.locale?.languageCode,
                                orElse: () => controller.languages[0]),
                            icon: const Icon(Icons.arrow_drop_down,
                                color: Colors.white),
                            items: controller.languages.map((lang) {
                              return DropdownMenuItem(
                                value: lang,
                                child: Row(
                                  children: [
                                    Text(lang.flag,
                                        style: const TextStyle(fontSize: 18)),
                                    const SizedBox(width: 8),
                                    Text(lang.name,
                                        style: const TextStyle(
                                            color: Colors.white)),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (LanguageModel? selectedLang) {
                              if (selectedLang != null) {
                                AppLanguages.select(selectedLang);
                              }
                            },
                          ),
                        ),

                        // Theme Toggle
                        IconButton(
                          onPressed: () async {
                            BAppTheme.setDark(
                                Theme.of(context).brightness !=
                                    Brightness.dark);
                            controller.update();
                          },
                          icon: Icon(
                              Theme.of(context).brightness == Brightness.dark ? Icons.brightness_6 : Icons.sunny,
                              color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
