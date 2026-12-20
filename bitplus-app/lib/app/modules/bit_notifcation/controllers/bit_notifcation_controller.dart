import 'package:bitplus/app/data/app_notification_model.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:get/get.dart';

class BitNotifcationController extends GetxController {
  List<AppNotificationModel> notifications = [];
  bool isLoading = true;

  Future<void> loadNotifications() async {
    isLoading = true;
    update();
    try {
      notifications = await ApiService().getNotifications();
      await ApiService().markNotificationsSeen();
    } catch (e) {
      showError(e);
    } finally {
      isLoading = false;
      update();
    }
  }

  @override
  void onReady() {
    super.onReady();
    loadNotifications();
  }
}
