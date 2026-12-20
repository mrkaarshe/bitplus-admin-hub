import 'package:bitplus/app/data/app_notification_model.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/sizes.dart';
import 'package:bitplus/utils/helpers.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

import '../controllers/bit_notifcation_controller.dart';

class BitNotifcationView extends GetView<BitNotifcationController> {
  const BitNotifcationView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<BitNotifcationController>(
      builder: (controller) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifcation History'),
            centerTitle: true,
            actions: [
              IconButton(onPressed: ()async{
                await controller.loadNotifications();
              }, icon: Icon(Icons.refresh))
            ],
          ),
          body: Container(
            padding: EdgeInsets.all(BSizes.defaultSpace),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,children: [
              Text('my_notifcation_history_key'.tr),
              SizedBox(height: 10),
              controller.isLoading? 
                   Padding(
                    padding: const EdgeInsets.only(top:30.0),
                    child: Center(child: CircularProgressIndicator()),
                  )
                  : Expanded(child: ListView(
                    children: [
                      ...controller.notifications.map((e) => NotificationCard(notification: e))
                    ],
                  )),
            ],),
          ),
        );
      }
    );
  }
}

class NotificationCard extends StatelessWidget {
  final AppNotificationModel notification;
  const NotificationCard({super.key, required this.notification});

  @override
  Widget build(BuildContext context) {
    return  Container(
      padding: EdgeInsets.only(bottom: 10),
      child: ListTile(tileColor: Get.isDarkMode?BColors.dark: BColors.white,
        leading: Icon(Icons.notifications_active_outlined,size: 25,),
        title: Text(notification.title),
        subtitle: Text(notification.body),
        trailing: Column(
          crossAxisAlignment:CrossAxisAlignment.end,
          children: [
            Text(Helper().formatDateTime(notification.createdAt).split('--')[0].toString()),
            Text(Helper().formatDateTime(notification.createdAt).split('--')[1].toString()),
          ],
        ),
      ),
    );
  }
}