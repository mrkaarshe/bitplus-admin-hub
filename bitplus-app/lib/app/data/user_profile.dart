import 'package:bitplus/utils/json.dart';

class UserProfile {
  final String fullName;
  final String number;
  final String? profileImage;
  final String? evcNumber;
  final String? edahabNumber;
  final String? usdtToken;

  const UserProfile({
    required this.fullName,
    required this.number,
    this.profileImage,
    this.evcNumber,
    this.edahabNumber,
    this.usdtToken,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        fullName: toText(json["full_name"]),
        number: toText(json["phone"]),
        profileImage: mediaUrl(json["profile_image"]),
        evcNumber: textOrNull(json["evc_number"]),
        edahabNumber: textOrNull(json["edahab_number"]),
        usdtToken: textOrNull(json["usdt_token"]),
      );
}
