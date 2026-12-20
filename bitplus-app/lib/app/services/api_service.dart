import 'package:bitplus/app/data/app_notification_model.dart';
import 'package:bitplus/app/data/bit_blus_config_model.dart';
import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:bitplus/app/data/exchange_rate_model.dart';
import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/services/api_client.dart';
import 'package:bitplus/utils/json.dart';
import 'package:dio/dio.dart';

class ApiService {
  Future<BitPlusConfigModel> getConfig() async =>
      BitPlusConfigModel.fromJson(await ApiClient.send('GET', '/config'));

  Future<List<PaymentGatewayModel>> getPaymentGateways() async =>
      _list(await ApiClient.send('GET', '/gateways'),
          PaymentGatewayModel.fromJson);

  Future<List<ExchangeRateModel>> getExchangeRates() async => _list(
      await ApiClient.send('GET', '/rates'), ExchangeRateModel.fromJson);

  /// The customer's transactions, newest first, and their completed total.
  Future<(List<BitTransactionModel>, double)> getMyTransactions() async {
    final data = await ApiClient.send('GET', '/transactions');
    return (
      _list(data['transactions'], BitTransactionModel.fromJson),
      toDouble(data['total_exchanged'])
    );
  }

  Future<BitTransactionModel> createTransaction(
          Map<String, dynamic> body) async =>
      BitTransactionModel.fromJson(
          await ApiClient.send('POST', '/transactions', body: body));

  /// "I have paid": asks staff to verify the payment sent from [fromNumber].
  Future<BitTransactionModel> confirmPayment(int id, String fromNumber) async {
    final data = await ApiClient.send('POST', '/transactions/$id/status',
        body: {'status': 'Payment Verification', 'from_number': fromNumber});
    return BitTransactionModel.fromJson(data['transaction']);
  }

  Future<List<AppNotificationModel>> getNotifications() async => _list(
      await ApiClient.send('GET', '/notifications'),
      AppNotificationModel.fromJson);

  Future<void> markNotificationsSeen() =>
      ApiClient.send('POST', '/notifications/seen');

  Future<Response> getTopCryptoCurrencies() => Dio().get(
      'https://api.coingecko.com/api/v3/coins/markets?vs_currency=usd&order=market_cap_desc&per_page=10&page=1');

  List<T> _list<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) =>
      [for (final e in (data as List? ?? [])) fromJson(e)];
}
