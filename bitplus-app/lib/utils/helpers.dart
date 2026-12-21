import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:url_launcher/url_launcher.dart';

/// This file contains helper functions and properties
class Helper {
  List<String> months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Aep',
    'Oct',
    'Nov',
    'Dec'
  ];
  List<String> hijriMonths = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    'Sha\'ban',
    'Ramadan',
    'Shawwal',
    'Dhu al-Qi\'dah',
    'Dhu al-Hijjah'
  ];

  String getMonthName(int month) {
    return months[month - 1];
  }

  String getTimeOfDay(DateTime now) {
    int hour = now.hour;
    if (hour >= 5 && hour < 12) {
      return 'Morning';
    } else if (hour >= 12 && hour < 17) {
      return 'Afternoon';
    } else if (hour >= 17 && hour < 21) {
      return 'Evening';
    } else {
      return 'Night';
    }
  }

  /// Generate Material color
  static MaterialColor generateMaterialColor(Color color) {
    return MaterialColor(color.value, {
      50: _generateTintColor(color, 0.9),
      100: _generateTintColor(color, 0.8),
      200: _generateTintColor(color, 0.6),
      300: _generateTintColor(color, 0.4),
      400: _generateTintColor(color, 0.2),
      500: color,
      600: _generateShadeColor(color, 0.1),
      700: _generateShadeColor(color, 0.2),
      800: _generateShadeColor(color, 0.3),
      900: _generateShadeColor(color, 0.4),
    });
  }

  // Helper functions for above function
  static int _generateTintValue(int value, double factor) =>
      max(0, min((value + ((255 - value) * factor)).round(), 255));

  static Color _generateTintColor(Color color, double factor) => Color.fromRGBO(
      _generateTintValue(color.red, factor),
      _generateTintValue(color.green, factor),
      _generateTintValue(color.blue, factor),
      1);

  static int _generateShadeValue(int value, double factor) =>
      max(0, min(value - (value * factor).round(), 255));

  static Color _generateShadeColor(Color color, double factor) =>
      Color.fromRGBO(
          _generateShadeValue(color.red, factor),
          _generateShadeValue(color.green, factor),
          _generateShadeValue(color.blue, factor),
          1);

  String change24HourTo12Hour(String time24) {
    // print(time24);
    String changed12Time = '';
    if (int.parse(time24.split(':')[0]) > 12) {
      var matchingTime = (int.parse(time24.split(':')[0]) - 12);
      changed12Time = '$matchingTime:${time24.split(':')[1]} PM';
    } else {
      changed12Time = '${time24.split(':')[0]}:${time24.split(':')[1]} AM';
    }
    return changed12Time;
  }

  bool isArabicText(String text) {
    for (int i = 0; i < text.length; i++) {
      int charCode = text.codeUnitAt(i);
      if (charCode >= 0x0600 && charCode <= 0x06FF) {
        return true; // Contains Arabic characters
      }
    }
    return false; // Does not contain Arabic characters
  }

  String? getDateAsString(DateTime date) {
    String result = '';
    DateTime today = DateTime.now();
    DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
    DateTime yesterday = DateTime.now().subtract(const Duration(days: 1));

    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      result = 'Maanta';
    } else if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      result = 'Shalay';
    } else if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      result = 'Barri';
    } else {
      result = date.toString().split(' ')[0];
    }

    return result;
  }

  String formatDateTimeAsFrappe(DateTime dateTime) {
    String formattedDate =
        '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}';
    return formattedDate;
  }

  String getDateAsName(DateTime time) {
    DateTime now = DateTime.now();
    if (time.year == now.year &&
        time.month == now.month &&
        time.day == now.day) {
      return 'Maanta';
    } else if (time.year == now.year &&
        time.month == now.month &&
        time.day == now.day - 1) {
      return 'Shalay';
    } else {
      return '${time.day} ${getMonthName(time.month)} ${time.year}';
    }
  }

  String customTimeAgo(DateTime d) {
    // <-- Custom method Time Show  (Display Example  ==> 'Today 7:00 PM')     // WhatsApp Time Show Status Shimila
    Duration diff = DateTime.now().difference(d);

    if (diff.inDays > 365) {
      return "${(diff.inDays / 365).floor()} ${(diff.inDays / 365).floor() == 1 ? "sano" : "sano"} ka-hor";
    }
    if (diff.inDays > 30) {
      return "${(diff.inDays / 30).floor()} ${(diff.inDays / 30).floor() == 1 ? "bil" : "bil"} ka-hor";
    }
    if (diff.inDays > 7) {
      return "${(diff.inDays / 7).floor()} ${(diff.inDays / 7).floor() == 1 ? "isbuuc" : "isbuuc"} ka-hor";
    }
    if (diff.inHours > 24) {
      return "${(diff.inHours / 24).floor()} ${(diff.inHours / 24).floor() == 1 ? "maalin" : "maalin"} ka-hor";
    }
    if (diff.inMinutes > 60) {
      return "${(diff.inMinutes / 60).floor()} ${(diff.inMinutes / 60).floor() == 1 ? "saac" : "saac"} ka-hor";
    }

    if (diff.inMinutes > 0) {
      return "${diff.inMinutes} ${diff.inMinutes == 1 ? "daqiiqad" : "daqiiqado"} ka-hor";
    }
    return "Hadda";
  }

  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required.';
    }

    // Regular expression for email validation
    final emailRegExp = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');

    if (!emailRegExp.hasMatch(value)) {
      return 'Invalid email address.';
    }

    return null;
  }

  static String? validateEmptyText(String? fieldName, String? value) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required.';
    }

    return null;
  }

  String formatCurrency(dynamic value) {
    if (value == null) return "\$0.00";

    double amount = double.tryParse(value.toString()) ?? 0.0;
    String formatted = amount.toStringAsFixed(2); // Ensure two decimal places

    // Add thousands separators (commas)
    RegExp regex = RegExp(r'\B(?=(\d{3})+(?!\d))');
    String integerPart =
        formatted.split('.')[0].replaceAllMapped(regex, (match) => ',');
    String decimalPart = formatted.split('.')[1];

    return "\$$integerPart.$decimalPart";
  }

  void launch(String address) async {
    final Uri url = Uri.parse(address);
    if (!await launchUrl(url)) {
      if (kDebugMode) print('Could not launch $url');
    }
  }

  String formatDateTime(DateTime dateTime) {
    // List of month names
    List<String> months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December"
    ];

    // Extract components
    int day = dateTime.day;
    String month = months[dateTime.month - 1].tr; // Get month name
    int year = dateTime.year;
    int hour = dateTime.hour;
    int minute = dateTime.minute;

    // Determine AM/PM
    String period = hour >= 12 ? "PM".tr : "AM".tr;
    hour = hour % 12 == 0 ? 12 : hour % 12; // Convert to 12-hour format

    // Ensure minutes always have two digits
    String minuteStr = minute < 10 ? "0$minute" : "$minute";

    // Format the final string with `--` separator
    return "$day $month $year--$hour:$minuteStr $period";
  }
}
