import 'package:bitplus/utils/constants.dart';

/// Readers for API values. The server sends money and percentages as decimal
/// strings ("98.00") and leaves unset text fields empty.

double toDouble(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

String toText(dynamic v) => v?.toString() ?? '';

String? textOrNull(dynamic v) {
  final text = toText(v).trim();
  return text.isEmpty ? null : text;
}

DateTime toLocalTime(dynamic v) =>
    DateTime.tryParse(toText(v))?.toLocal() ?? DateTime.now();

/// Full address of an uploaded image, or null when there is none.
String? mediaUrl(dynamic v) {
  final path = textOrNull(v);
  if (path == null || path.startsWith('http')) return path;
  return path.startsWith('/') ? '$kEND_POINT_URL$path' : '$kEND_POINT_URL/$path';
}
