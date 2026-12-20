import 'package:bitplus/utils/json.dart';

class AppNotificationModel {
  final String title;
  final String body;
  final DateTime createdAt;

  const AppNotificationModel(
      {required this.title, required this.body, required this.createdAt});

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) =>
      AppNotificationModel(
        title: toText(json["title"]),
        body: toText(json["body"]),
        createdAt: toLocalTime(json["created_at"]),
      );
}
