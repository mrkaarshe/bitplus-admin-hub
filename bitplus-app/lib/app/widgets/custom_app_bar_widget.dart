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
      shadowColor: Colors.black26,
      leadingWidth: 64,
      title: Image.asset(BImages.logo,
          width: 100,
          // The logo has white and dark red parts; one colour reads on both themes.
          color: Theme.of(context).brightness == Brightness.light
              ? BColors.primary
              : BColors.primaryOnDark),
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
