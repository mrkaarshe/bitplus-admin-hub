import 'package:bitplus/utils/theme/widget_themes/appbar_theme.dart';
import 'package:bitplus/utils/theme/widget_themes/bottom_sheet_theme.dart';
import 'package:bitplus/utils/theme/widget_themes/checkbox_theme.dart';
import 'package:bitplus/utils/theme/widget_themes/chip_theme.dart';
import 'package:bitplus/utils/theme/widget_themes/text_field_theme.dart';
import 'package:bitplus/utils/theme/widget_themes/text_theme.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import 'widget_themes/elevated_button_theme.dart';
import 'widget_themes/outlined_button_theme.dart';

class BAppTheme {
  BAppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    disabledColor: BColors.grey,
    brightness: Brightness.light,
    primaryColor: BColors.primary,
    textTheme: BTextTheme.lightTextTheme,
    chipTheme: BChipTheme.lightChipTheme,
    scaffoldBackgroundColor: const Color(0xFFF4F5FA),
    cardColor: BColors.white,
    // cardTheme: CardTheme(
    //   color: BColors.white, // Light Background
    //   shadowColor: Colors.grey.withOpacity(0.2), // Soft shadow
    //   elevation: 3, // Slight elevation for a floating effect
    //   margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    //   shape: RoundedRectangleBorder(
    //     borderRadius: BorderRadius.circular(16), // Smooth rounded corners
    //     side: BorderSide(
    //         color: Colors.grey.withOpacity(0.2)), // Soft border for elegance
    //   ),
    // ),
    appBarTheme: BAppBarTheme.lightAppBarTheme,
    checkboxTheme: BCheckboxTheme.lightCheckboxTheme,
    bottomSheetTheme: BBottomSheetTheme.lightBottomSheetTheme,
    elevatedButtonTheme: BElevatedButtonTheme.lightElevatedButtonTheme,
    outlinedButtonTheme: BOutlinedButtonTheme.lightOutlinedButtonTheme,
    inputDecorationTheme: BTextFormFieldTheme.lightInputDecorationTheme,
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    disabledColor: BColors.grey,
    brightness: Brightness.dark,
    primaryColor: BColors.primary,
    textTheme: BTextTheme.darkTextTheme,
    chipTheme: BChipTheme.darkChipTheme,
    scaffoldBackgroundColor: Colors.blueGrey[900],
    cardColor: BColors.dark,
    // Dark Theme - Card Theme
    // cardTheme: CardTheme(
    //   color: BColors.darkGrey, // Dark Background
    //   shadowColor:
    //       Colors.black.withOpacity(0.8), // Stronger shadow for better contrast
    //   elevation: 5, // Higher elevation for a premium feel
    //   margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    //   shape: RoundedRectangleBorder(
    //     borderRadius: BorderRadius.circular(16), // Smooth rounded corners
    //     side: BorderSide(
    //         color: Colors.white.withOpacity(0.1)), // Subtle border for clarity
    //   ),
    // ),

    appBarTheme: BAppBarTheme.darkAppBarTheme,
    checkboxTheme: BCheckboxTheme.darkCheckboxTheme,
    bottomSheetTheme: BBottomSheetTheme.darkBottomSheetTheme,
    elevatedButtonTheme: BElevatedButtonTheme.darkElevatedButtonTheme,
    outlinedButtonTheme: BOutlinedButtonTheme.darkOutlinedButtonTheme,
    inputDecorationTheme: BTextFormFieldTheme.darkInputDecorationTheme,
  );
}
