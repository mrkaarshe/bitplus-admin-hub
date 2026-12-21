import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import '../controllers/login_controller.dart';
import 'package:bitplus/utils/constants/sizes.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LoginController>(
      builder: (controller) {
        return Scaffold(
          body: Stack(
            children: [
              // Background Image
              Positioned.fill(
                child: Image.asset(
                  BImages.onBoardingImage2,
                  fit: BoxFit.cover,
                ),
              ),

              // Black Overlay
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.6),
                ),
              ),

              // Authentication Form (Positioned at the right-bottom with left margin)
              Positioned(
                bottom: 0,
                right: 0, // Aligns to the right
                child: Container(
                  width: MediaQuery.of(context).size.width *
                      0.98, // 70% width to leave space on the left
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 30),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30.0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(-4, -4), // Shadow on top-left
                      ),
                    ],
                  ),
                  child: Form(
                    key: controller.formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Welcome Text
                        Text(
                          'welcome_to_key'.tr,
                          style: const TextStyle(
                              fontSize: 25, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const Text(
                          'Bit Plus',
                          style: TextStyle(fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const Divider(color: Colors.grey),
                        const SizedBox(height: 20),

                        // Phone Number Field
                        // Phone numbers read left to right in every language.
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: IntlPhoneField(
                            initialCountryCode: 'SO',
                            invalidNumberMessage: 'Phone number is not valid'.tr,
                            disableLengthCheck: true,
                            countries: [
                              Country(
                                name: "Somalia",
                                nameTranslations: {
                                  "sk": "Somálsko",
                                  "se": "Somália",
                                  "pl": "Somalia",
                                  "no": "Somalia",
                                  "ja": "ソマリア",
                                  "it": "Somalia",
                                  "zh": "索马里",
                                  "nl": "Somalië",
                                  "de": "Somalia",
                                  "fr": "Somalie",
                                  "es": "Somalia",
                                  "en": "Somalia",
                                  "pt_BR": "Somália",
                                  "sr-Cyrl": "Сомалија",
                                  "sr-Latn": "Somalija",
                                  "zh_TW": "索馬利亞",
                                  "tr": "Somali",
                                  "ro": "Somalia",
                                  "ar": "الصومال",
                                  "fa": "سومالی",
                                  "yue": "索馬里"
                                },
                                flag: "🇸🇴",
                                code: "SO",
                                dialCode: "252",
                                minLength: 8,
                                maxLength: 8,
                              ),
                              Country(
                                name: "Kenya",
                                nameTranslations: {
                                  "sk": "Keňa",
                                  "se": "Kenia",
                                  "pl": "Kenia",
                                  "no": "Kenya",
                                  "ja": "ケニア",
                                  "it": "Kenya",
                                  "zh": "肯尼亚",
                                  "nl": "Kenia",
                                  "de": "Kenia",
                                  "fr": "Kenya",
                                  "es": "Kenia",
                                  "en": "Kenya",
                                  "pt_BR": "Quênia",
                                  "sr-Cyrl": "Кенија",
                                  "sr-Latn": "Kenija",
                                  "zh_TW": "肯亞",
                                  "tr": "Kenya",
                                  "ro": "Kenya",
                                  "ar": "كينيا",
                                  "fa": "كنيا",
                                  "yue": "肯雅"
                                },
                                flag: "🇰🇪",
                                code: "KE",
                                dialCode: "254",
                                minLength: 10,
                                maxLength: 10,
                              ),
                            ],
                            validator: (value) {
                              if (value == null || value.number.isEmpty) {
                                return 'Phone number is required'.tr;
                              } else if (value.number.length < 7) {
                                return 'Phone number is not valid'.tr;
                              }
                              return null;
                            },
                            onChanged: (phone) async {
                              if (phone.number.length > 6) {
                                controller.loginBodyJson['usr'] =
                                    phone.completeNumber;
                                controller.update();
                                await controller
                                    .checkUserExists(phone.completeNumber);
                              }
                            },
                            decoration: InputDecoration(
                              hintText: "6xxxxxx",
                              suffixIcon: controller.checkingUser
                                  ? const Padding(
                                      padding: EdgeInsets.all(16.0),
                                      child: SizedBox(
                                        width: 27,
                                        height: 27,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    )
                                  : Icon(
                                      controller.userExists == true
                                          ? Icons.check_circle
                                          : Icons.check_circle,
                                      color: controller.userExists == true
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: BSizes.spaceBtwInputFields),

                        // Password Field for New User
                        TextFormField(
                          obscureText: controller.passwordIsHidden,
                          validator: (value) =>
                              value!.isEmpty ? 'Pin is required'.tr : null,
                          decoration: InputDecoration(
                            labelText: "Pin".tr,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: controller.hidePassword,
                              icon: Icon(controller.passwordIsHidden
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                            ),
                          ),
                          onChanged: (value) {
                            controller.loginBodyJson['pwd'] = value;
                          },
                        ),

                        // forget password button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                // Get.toNamed('/forgot-password');
                              },
                              child: Text("Forgot Password?".tr),
                            ),
                          ],
                        ),
                        SizedBox(height: 5),
                        // Submit Button
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: controller.authenticateIsLoading
                                    ? null
                                    : () async {
                                        if (controller.formKey.currentState!
                                            .validate()) {
                                          await controller.login();
                                        }
                                      },
                                child: controller.authenticateIsLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2)
                                    : Text("login_key".tr),
                              ),
                            ),
                          ],
                        ),
                        // I dont't have an account button register now
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("i_dont't_have_an_account?_key".tr),
                            TextButton(
                              onPressed: () {
                                Get.offNamed(Routes.SIGN_UP);
                              },
                              child: Text("register_now_key".tr),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
