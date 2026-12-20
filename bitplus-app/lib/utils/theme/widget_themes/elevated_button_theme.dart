import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/sizes.dart';

class BElevatedButtonTheme {
  BElevatedButtonTheme._(); // To prevent instances

  /* -- Light Theme -- */
  static final lightElevatedButtonTheme = ElevatedButtonThemeData(
    style: ButtonStyle(
      elevation: WidgetStateProperty.all(0),

      // Background Color based on State
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return BColors.primary.withOpacity(0.5); // Use faded primary when disabled
        }
        return BColors.primary;
      }),

      // Foreground (Text/Icon) Color
      foregroundColor: WidgetStateProperty.all(BColors.light),

      // Border Side - Avoid always setting primary border
      // side: WidgetStateProperty.resolveWith((states) {
      //   if (states.contains(WidgetState.disabled)) {
      //     return BorderSide(color: BColors.primary.withOpacity(0.5)); // Faded border when disabled
      //   }
      //   return BorderSide(color: BColors.primary); // Normal border
      // }),

      // Padding & Shape
      padding: WidgetStateProperty.all(
          EdgeInsets.symmetric(vertical: BSizes.buttonHeight)),
      shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(BSizes.buttonRadius))),

      // Text Style
      textStyle: WidgetStateProperty.all(
          TextStyle(fontSize: 16, color: BColors.textWhite, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
    ),
  );

  /* -- Dark Theme -- */
  static final darkElevatedButtonTheme = ElevatedButtonThemeData(
    style: ButtonStyle(
      elevation: WidgetStateProperty.all(0),

      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return BColors.primary.withOpacity(0.5);
        }
        return BColors.primary;
      }),


      foregroundColor: WidgetStateProperty.all(BColors.light),

      // side: WidgetStateProperty.resolveWith((states) {
      //   if (states.contains(WidgetState.disabled)) {
      //     return BorderSide(color: BColors.primary.withOpacity(0.5));
      //   }
      //   return BorderSide(color: BColors.primary);
      // }),

      // Padding & Shape
      padding: MaterialStateProperty.all(
          EdgeInsets.symmetric(vertical: BSizes.buttonHeight)),
      shape: MaterialStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(BSizes.buttonRadius))),

      // Text Style
      textStyle: MaterialStateProperty.all(
          TextStyle(fontSize: 16, color: BColors.textWhite, fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
    ),
  );
}
