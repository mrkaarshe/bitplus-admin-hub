import 'package:bitplus/app/modules/profile/controllers/profile_controller.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SupportView extends GetView<ProfileController> {
  const SupportView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(BSizes.defaultSpace),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('update_user_info'.tr,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
          SizedBox(height: 4),
          Text(
            'please_update_your_extra_information_about_the_payment_key'.tr,
          ),
          Divider(),
          SizedBox(height: 10),
        ]),
      ),
    );
  }
}
