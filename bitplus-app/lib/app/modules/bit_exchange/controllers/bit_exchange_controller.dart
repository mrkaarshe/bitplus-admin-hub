import 'package:bitplus/app/data/exchange_rate_model.dart';
import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/data/user_profile.dart';
import 'package:bitplus/app/modules/profile/controllers/profile_controller.dart';
import 'package:bitplus/app/routes/app_pages.dart';
import 'package:bitplus/app/services/api_service.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BitExchangeController extends GetxController {
  UserProfile? get currentUser => Get.find<ProfileController>().currentUser;
  bool creatingBitTransactionIsLoading = false;
  TextEditingController amountController = TextEditingController();

  List<PaymentGatewayModel> paymentGateways = [];
  List<ExchangeRateModel> exchangeRates = [];
  PaymentGatewayModel? selectedPaymentGateway;

  Map<String, dynamic> exchangeJson = {
    "from_exchange": "USD",
    "to_exchange": "USDT",
    "from_name": "",
    "from_number": "",
    "to_name": "",
    "to_number": "",
    "amount": 0.0,
    "rate": "",
    "balance": 0.0
  };

  /// The customer's own wallet for a currency: its name and number.
  (String, String) _wallet(String currency) {
    final user = currentUser;
    if (currency == "USDT") return ("TRC20 / USDT", user?.usdtToken ?? "");
    if (user?.evcNumber != null) {
      return ("EVC +/ Sahal / Zaad / Jeeb", user!.evcNumber!);
    }
    return ("eDahab", user?.edahabNumber ?? "");
  }

  /// Fills both sides from the profile and picks a gateway that takes the
  /// currency being sent.
  void applyDefaults() {
    final from = exchangeJson["from_exchange"], to = exchangeJson["to_exchange"];
    final (fromName, fromNumber) = _wallet(from);
    final (toName, toNumber) = _wallet(to);
    exchangeJson.addAll({
      "from_name": fromName,
      "from_number": fromNumber,
      "to_name": toName,
      "to_number": toNumber,
    });
    selectedPaymentGateway =
        paymentGateways.firstWhereOrNull((g) => g.paymentType == from);
    calculateExchangeAmount();
  }

  /// **Swaps the exchange types and recalculates the exchange amount**
  void swapExchangeTypes() {
    final from = exchangeJson["from_exchange"];
    exchangeJson["from_exchange"] = exchangeJson["to_exchange"];
    exchangeJson["to_exchange"] = from;
    applyDefaults();
  }

  /// Preview only: the server computes the final fee the same way, rounding
  /// the fee to cents.
  void calculateExchangeAmount() {
    final double amount = exchangeJson["amount"];
    final rate = exchangeRates
        .firstWhereOrNull((r) => r.currency == exchangeJson["to_exchange"])
        ?.rate;
    exchangeJson["rate"] = rate == null ? "" : "$rate %";
    // Without a rate there is nothing honest to show, so ordering stays off.
    exchangeJson["balance"] =
        rate == null ? 0.0 : amount - (amount * rate).roundToDouble() / 100;
    update();
  }

  /// Loads gateways and rates.
  Future<void> loadCatalog() async {
    try {
      paymentGateways = await ApiService().getPaymentGateways();
      exchangeRates = await ApiService().getExchangeRates();
      applyDefaults();
    } catch (e) {
      debugPrint("Loading gateways and rates: $e");
      showError(e);
    }
  }

  // **Create Bit Transaciton***
  Future<void> createBitTransaction() async {
    final gateway = selectedPaymentGateway;
    if (gateway == null) {
      showError('No payment method is available for this currency.');
      return;
    }
    if ((exchangeJson['to_number'] as String).trim().isEmpty) {
      showError('Enter the number or wallet where we send your money.');
      return;
    }
    creatingBitTransactionIsLoading = true;
    update();
    try {
      final transaction = await ApiService().createTransaction({
        "from_exchange": exchangeJson['from_exchange'],
        "to_exchange": exchangeJson['to_exchange'],
        "amount": exchangeJson["amount"],
        "from_name": exchangeJson['from_exchange'] == "USD"
            ? gateway.gateway
            : exchangeJson['from_name'],
        "from_number": (exchangeJson['from_number'] as String).isEmpty
            ? currentUser?.number
            : exchangeJson['from_number'],
        "to_name": exchangeJson['to_name'],
        "to_number": exchangeJson['to_number'],
        "payment_gateway_id": gateway.id,
      });
      Get.offNamed(Routes.BIT_CHECKOUT, arguments: transaction);
    } catch (e) {
      showError(e);
    } finally {
      creatingBitTransactionIsLoading = false;
      update();
    }
  }

  @override
  void onReady() {
    super.onReady();
    loadCatalog();
  }
}
