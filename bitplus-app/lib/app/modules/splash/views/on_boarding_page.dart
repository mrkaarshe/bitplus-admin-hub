import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../utils/constants/sizes.dart';

class OnBoardingPage extends StatelessWidget {
  /// Widget for displaying content on an onboarding page.
  const OnBoardingPage({
    super.key,
    required this.image,
    required this.title,
    required this.subTitle,
  });

  final String image, title, subTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Display the onboarding image
        Image(
          height: Get.height / 1.4,
          fit: BoxFit.cover,
          image: AssetImage(image),
        ),
        SizedBox(height: 25),
        // Display the onboarding title
        Text(title,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center),
        const SizedBox(height: BSizes.spaceBtwItems),
        // Display the onboarding subtitle
        Padding(
          padding: const EdgeInsets.only(left: 8.0, right: 8.0),
          child: Text(subTitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
