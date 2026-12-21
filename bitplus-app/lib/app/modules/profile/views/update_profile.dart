import 'package:bitplus/app/modules/profile/controllers/profile_controller.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class UpdateProfileView extends GetView<ProfileController> {
  const UpdateProfileView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(builder: (controller) {
      return Form(
        key: controller.formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(BSizes.defaultSpace),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('update_user_info'.tr,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
                  SizedBox(height: 4),
                  Text(
                    'please_update_your_extra_information_about_the_payment_key'
                        .tr,
                  ),
                  Divider(),
                  SizedBox(height: 10),

// EVC NUMBER FIELD
                  TextFormField(
                    initialValue: controller.profileDataJSON["evc_number"],
                    maxLines: null,
                    onChanged: (v) {
                      controller.profileDataJSON["evc_number"] = v;
                      controller.update();
                    },
                    validator: (value) {
                      final edahab = controller.profileDataJSON["edahab_number"]
                              ?.toString()
                              .trim() ??
                          "";
                      final evc = value?.trim() ?? "";

                      // At least one number must be filled
                      if (evc.isEmpty && edahab.isEmpty) {
                        return "Please enter at least one number (EVC or E-Dahab)".tr;
                      }

                      if (evc.isNotEmpty) {
                        if (evc.length < 8) {
                          return "EVC number must be at least 8 digits".tr;
                        }

                        if (!RegExp(r'^(?:\+?2526|06|6)\d{6,}$')
                            .hasMatch(evc)) {
                          return "EVC number must start with +2526, 06 or 6".tr;
                        }
                      }

                      return null;
                    },
                    decoration: InputDecoration(
                      fillColor: Theme.of(context).cardColor,
                      filled: true,
                      hintText: "252 6 xxx xxxx",
                      label: Text("EVC +/ Sahal / Zaad / Jeeb / Telesom"),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.asset(BImages.evcLogo, width: 100),
                      ),
                    ),
                  ),

                  SizedBox(height: 14),

// E-DAHAB NUMBER FIELD
                  TextFormField(
                    initialValue: controller.profileDataJSON["edahab_number"],
                    maxLines: null,
                    onChanged: (v) {
                      controller.profileDataJSON["edahab_number"] = v;
                      controller.update();
                    },
                    validator: (value) {
                      final evc = controller.profileDataJSON["evc_number"]
                              ?.toString()
                              .trim() ??
                          "";
                      final edahab = value?.trim() ?? "";

                      // At least one number must be filled
                      if (edahab.isEmpty && evc.isEmpty) {
                        return "Please enter at least one number (EVC or E-Dahab)".tr;
                      }

                      if (edahab.isNotEmpty) {
                        if (edahab.length < 8) {
                          return "E-Dahab number must be at least 8 digits".tr;
                        }

                        if (!RegExp(r'^(?:\+?25262|062|62)\d{6,}$')
                            .hasMatch(edahab)) {
                          return "E-Dahab number must start with +25262, 062 or 62".tr;
                        }
                      }

                      return null;
                    },
                    decoration: InputDecoration(
                      fillColor: Theme.of(context).cardColor,
                      filled: true,
                      hintText: "252 62 xxx xxxx",
                      label: Text("E-Dahab"),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.asset(BImages.eDahabLogo, width: 80),
                      ),
                    ),
                  ),

                  SizedBox(height: 20),

                  TextFormField(
                      keyboardType: TextInputType.multiline,
                      initialValue: controller.profileDataJSON["usdt_token"],
                      maxLines: null,
                      onChanged: (v) => {
                            controller.profileDataJSON["usdt_token"] = v,
                            controller.update(),
                          },
                      validator: (value) {
                        if (value!.isEmpty) {
                          return "Please enter your USDT token".tr;
                        } else if (value.length < 20) {
                          return "USDT token must be at least 20 characters long".tr;
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                          fillColor:
                              Theme.of(context).cardColor,
                          filled: true,
                          hintText: "USDT Token".tr,
                          label: Text("TRC20 / USDT"),
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Image.asset(BImages.usdtLogo, width: 20),
                          ))),
                ]),
          ),
          bottomNavigationBar: Container(
            padding: EdgeInsets.all(BSizes.defaultSpace),
            decoration: BoxDecoration(
                color: Theme.of(context).cardColor),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  style: ButtonStyle(
                    backgroundColor:
                        WidgetStateProperty.all<Color>(BColors.grey),
                    foregroundColor:
                        WidgetStateProperty.all<Color>(BColors.dark),
                    padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
                        EdgeInsets.all(14)),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text("      ${"Skip".tr}       "),
                ),
                SizedBox(width: 20),
                Expanded(
                  child: ElevatedButton(
                    style: ButtonStyle(
                      padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
                          EdgeInsets.all(14)),
                    ),
                    onPressed: controller.saveProfileIsLoading
                        ? null
                        : () async {
                            controller.formKey.currentState!.save();
                            if (controller.formKey.currentState!.validate()) {
                              controller.saveProfileIsLoading = true;
                              await controller.updateUserProfile();
                            }
                          },
                    child: controller.saveProfileIsLoading
                        ? CircularProgressIndicator()
                        : Text("Save".tr),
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
