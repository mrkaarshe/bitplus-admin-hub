import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Widget>?  actions;
  const CustomAppBar({super.key, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(56); // Standard AppBar height

  @override
  Widget build(BuildContext context) {
    return AppBar(
      centerTitle: true,
      elevation: 2,
      shadowColor: Colors.grey.shade100,
      leadingWidth: 64,
      title: Image.asset(BImages.logo, width: 100),
      leading: Padding(
        padding: const EdgeInsets.only(left: 20),
        child: CircleAvatar(
          backgroundColor: BColors.primary,
          radius: 24,
          foregroundImage: AssetImage(BImages.userProfileImage),
        ),
      ),
      actions:actions,
    );
  }
}
