import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/utils/constants.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import 'package:get_storage/get_storage.dart';

/// A failed request, with a message that can be shown to the customer.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Talks to the Go API (`/api/v1`). Every answer is
/// `{success: true, data: …}` or `{success: false, message: …}`.
class ApiClient {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: '$kEND_POINT_URL/api/v1',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    validateStatus: (_) => true,
  ));

  /// Sends a request and returns its `data`. Throws [ApiException] on failure.
  static Future<dynamic> send(String method, String path,
      {Map<String, dynamic>? body}) async {
    final String? token = GetStorage().read(kUSER_TOKEN);
    final Response response;
    try {
      response = await _dio.request(
        path,
        data: body,
        options: Options(method: method, headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );
    } on DioException {
      throw const ApiException(
          'Cannot reach the server. Check your internet connection.');
    }

    final json = response.data;
    if (json is Map && json['success'] == true) return json['data'];

    // The session ended (expired, or the account was disabled).
    if (response.statusCode == 401 && token != null) {
      await GetStorage().remove(kUSER_TOKEN);
      Get.offAllNamed(Routes.START_UP_PAGE);
      throw const ApiException('Session expired. Please log in again.', 401);
    }
    final message = json is Map ? json['message'] : null;
    throw ApiException(
        message is String
            ? message
            : 'Something went wrong. Please try again later.',
        response.statusCode);
  }
}
