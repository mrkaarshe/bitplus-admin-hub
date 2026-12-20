import 'package:flutter/material.dart';
import '../../constants/colors.dart';

class BChipTheme {
  BChipTheme._();

  static ChipThemeData lightChipTheme = ChipThemeData(
    checkmarkColor: BColors.white,
    selectedColor: BColors.primary,
    disabledColor: BColors.grey.withOpacity(0.4),
    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
    labelStyle: const TextStyle(color: BColors.black, fontFamily: 'Poppins'),
  );

  static ChipThemeData darkChipTheme = const ChipThemeData(
    checkmarkColor: BColors.white,
    selectedColor: BColors.primary,
    disabledColor: BColors.darkerGrey,
    padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
    labelStyle: TextStyle(color: BColors.white, fontFamily: 'Poppins'),
  );
}
