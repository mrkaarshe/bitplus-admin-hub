import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class BitTransactionController extends GetxController {
  List<BitTransactionModel> transactions = [];
  List<BitTransactionModel> filtredTransactions = [];

  // Same spelling as the server's statuses.
  final List<String> status = [
    'All',
    'Pending',
    'Payment Verification',
    'Processing',
    'Completed',
    'Canceled',
    'Failed',
  ];
  String selectedStatus = 'All';

  double totalCompletedBalance = 0.0;
  bool isLoading = true;

  /// Why the last load failed, or null.
  String? error;

  void filterTransaction(String status) {
    selectedStatus = status;
    filtredTransactions = status == 'All'
        ? transactions
        : transactions.where((t) => t.exchangeStatus == status).toList();
    update();
  }

  Future<void> getMyTransaction() async {
    try {
      final (list, total) = await ApiService().getMyTransactions();
      transactions = list;
      totalCompletedBalance = total;
      error = null;
    } catch (e) {
      debugPrint('Loading transactions: $e');
      error = e.toString();
    } finally {
      isLoading = false;
      filterTransaction(selectedStatus);
    }
  }

  @override
  void onInit() {
    super.onInit();
    getMyTransaction();
  }
}
