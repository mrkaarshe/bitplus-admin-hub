import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../constants/sizes.dart';

class BTextFormFieldTheme {
  BTextFormFieldTheme._();

  static InputDecorationTheme lightInputDecorationTheme = InputDecorationTheme(
    errorMaxLines: 3,
    prefixIconColor: BColors.darkGrey,
    suffixIconColor: BColors.darkGrey,
    // constraints: const BoxConstraints.expand(height: BSizes.inputFieldHeight),
    labelStyle: const TextStyle().copyWith(fontSize: BSizes.fontSizeMd, color: BColors.black, fontFamily: 'Poppins'),
    hintStyle: const TextStyle().copyWith(fontSize: BSizes.fontSizeSm, color: BColors.mutedOnLight, fontFamily: 'Poppins'),
    errorStyle: const TextStyle().copyWith(fontStyle: FontStyle.normal, fontFamily: 'Poppins'),
    floatingLabelStyle: const TextStyle().copyWith(color: BColors.black.withOpacity(0.8), fontFamily: 'Poppins'),
    border: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.grey),
    ),
    enabledBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.grey),
    ),
    focusedBorder:const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.dark),
    ),
    errorBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.warning),
    ),
    focusedErrorBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 2, color: BColors.warning),
    ),
  );

  static InputDecorationTheme darkInputDecorationTheme = InputDecorationTheme(
    errorMaxLines: 2,
    prefixIconColor: BColors.mutedOnDark,
    suffixIconColor: BColors.mutedOnDark,
    // constraints: const BoxConstraints.expand(height: BSizes.inputFieldHeight),
    labelStyle: const TextStyle().copyWith(fontSize: BSizes.fontSizeMd, color: BColors.white, fontFamily: 'Poppins'),
    hintStyle: const TextStyle().copyWith(fontSize: BSizes.fontSizeSm, color: BColors.mutedOnDark, fontFamily: 'Poppins'),
    floatingLabelStyle: const TextStyle().copyWith(color: BColors.white.withOpacity(0.8), fontFamily: 'Poppins'),
    border: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.darkLine),
    ),
    enabledBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.darkLine),
    ),
    focusedBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.white),
    ),
    errorBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 1, color: BColors.warning),
    ),
    focusedErrorBorder: const OutlineInputBorder().copyWith(
      borderRadius: BorderRadius.circular(BSizes.inputFieldRadius),
      borderSide: const BorderSide(width: 2, color: BColors.warning),
    ),
  );
}
