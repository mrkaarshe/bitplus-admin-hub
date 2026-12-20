import 'package:bitplus/app/data/user_profile.dart';
import 'package:bitplus/app/services/api_client.dart';
import 'package:bitplus/utils/constants.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get_storage/get_storage.dart';

class AuthService {
  final storage = GetStorage();

  bool get isSignedIn => storage.read(kUSER_TOKEN) != null;

  Future<bool> userExists(String phone) async {
    final data =
        await ApiClient.send('POST', '/auth/check', body: {'usr': phone});
    return data['exist'] == true;
  }

  Future<void> login({required String phone, required String pin}) async =>
      _startSession(await ApiClient.send('POST', '/auth/login',
          body: {'usr': phone, 'pwd': pin}));

  Future<void> register(
          {required String phone,
          required String pin,
          required String fullName}) async =>
      _startSession(await ApiClient.send('POST', '/auth/register',
          body: {'mobile_no': phone, 'pin': pin, 'full_name': fullName}));

  Future<void> _startSession(dynamic session) async {
    if (session['user']['role'] != 'customer') {
      throw const ApiException(
          'This is a staff account. Please use the BitPlus admin hub.');
    }
    await storage.write(kUSER_TOKEN, session['token']);
    await storage.write(kUSER_INFO, session['user']);
  }

  /// The profile saved on this phone, available without a connection.
  UserProfile? savedUser() {
    final json = storage.read(kUSER_INFO);
    return json is Map
        ? UserProfile.fromJson(Map<String, dynamic>.from(json))
        : null;
  }

  /// Loads the profile from the server and saves it on this phone.
  Future<UserProfile> loadUser() async {
    final json = await ApiClient.send('GET', '/me');
    await storage.write(kUSER_INFO, json);
    return UserProfile.fromJson(json);
  }

  Future<void> updateProfile(Map<String, dynamic> body) async =>
      storage.write(kUSER_INFO, await ApiClient.send('PUT', '/me', body: body));

  Future<void> signOut() async {
    try {
      // Stop push messages for this account on this phone.
      await ApiClient.send('PUT', '/me/fcm-token', body: {'token': ''});
    } catch (e) {
      debugPrint('Sign out: $e');
    }
    await storage.remove(kUSER_TOKEN);
    await storage.remove(kUSER_INFO);
  }

  Future<void> registerPushToken() async {
    if (kIsWeb) return; // Firebase is not configured for web.
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await ApiClient.send('PUT', '/me/fcm-token', body: {'token': token});
    } catch (e) {
      debugPrint('Push token: $e');
    }
  }
}
