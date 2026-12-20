import 'package:bitplus/utils/json.dart';

class BitPlusConfigModel {
  final String appTitle;
  final String appSubtitle;
  final String appVersion;
  final String contactNumber;

  const BitPlusConfigModel({
    required this.appTitle,
    required this.appSubtitle,
    required this.appVersion,
    required this.contactNumber,
  });

  factory BitPlusConfigModel.fromJson(Map<String, dynamic> json) =>
      BitPlusConfigModel(
        appTitle: toText(json["app_title"]),
        appSubtitle: toText(json["app_subtitle"]),
        appVersion: toText(json["app_version"]),
        contactNumber: toText(json["contact_number"]),
      );
}
