import 'package:bitplus/app/data/crypto_info_model.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

class DashboardController extends GetxController {
  bool isLoading = false;
  List<CryptoInfoModel> topCurrencies = [];

  getTopCryptoCurrencies() async {
    isLoading = true;
    update();
    try {
      Response response = await ApiService().getTopCryptoCurrencies();
      if (response.statusCode == 200) {
        topCurrencies = (response.data as List)
            .map((e) => CryptoInfoModel.fromJson(e))
            .toList();
      } else {
        Get.snackbar("Error".tr, "Failed to load data".tr);
      }
      isLoading = false;
      update();
    } catch (e) {
      print(e);
    } finally {
      isLoading = false;
      update();
    }
  }

  final count = 0.obs;
  @override
  void onInit() async {
    await getTopCryptoCurrencies();
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
  }

  @override
  void onClose() {
    super.onClose();
  }

  void increment() => count.value++;
}
