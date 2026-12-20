import 'package:bitplus/app/modules/bit_transaction/controllers/bit_transaction_controller.dart';
import 'package:bitplus/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'app/routes/app_pages.dart';
import 'utils/theme/theme.dart';
import 'utils/translation/translation_file.dart';

Future<void> updateTheFunctions() async {
  BitTransactionController bitTransCont;

  // Check if the controller is already registered
  if (Get.isRegistered<BitTransactionController>()) {
    bitTransCont =
        Get.find<BitTransactionController>(); // Get existing controller
  } else {
    bitTransCont = Get.put(BitTransactionController()); // Create new instance
  }

  await bitTransCont.getMyTransaction();
}

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("📩 Handling background message: ${message.messageId}");
  updateTheFunctions();
}

/// Firebase Messaging Service
class FirebaseMessagingService {
  static final FirebaseMessaging _firebaseMessaging =
      FirebaseMessaging.instance;

  /// Initialize Firebase and Notification settings
  static Future<void> initialize() async {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    debugPrint("✅ Firebase Initialized.");

    // Request Notification Permission
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint("🔔 Notifications permission granted.");
    } else {
      debugPrint("🚫 Notifications permission denied.");
    }

    // Listen for foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("📩 Foreground Message: ${message.notification?.title}");
      Get.snackbar(
          "${message.notification?.title}", "${message.notification?.body}",
          borderRadius: 4,
          duration: Duration(seconds: 4),
          backgroundColor: Colors.green.withOpacity(0.5));
      updateTheFunctions();
    });

    // Listen for background messages
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Listen for messages when app is opened from terminated state
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("📬 Notification clicked while app was terminated.");
    });
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase is not configured for web (see firebase_options.dart).
  if (!kIsWeb) {
    await FirebaseMessagingService.initialize();
  }
  await GetStorage.init();

  bool isDarkMode = GetStorage().read('isDarkMode') ?? false;
  runApp(GetMaterialApp(
      title: "BitPlus",
      initialRoute: AppPages.INITIAL,
      locale: Locale('en', 'US'),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: BAppTheme.lightTheme,
      darkTheme: BAppTheme.darkTheme,
      translations: TranslationFile(),
      getPages: AppPages.routes,
      debugShowCheckedModeBanner: false));
}
