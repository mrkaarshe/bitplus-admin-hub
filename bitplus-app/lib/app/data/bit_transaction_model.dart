import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/utils/json.dart';

class BitTransactionModel {
  final int id;

  /// Reference shown to the customer (BTR-…).
  final String name;
  final DateTime creation;
  final DateTime modified;
  final String exchangeStatus;
  final String fromExchange;
  final String toExchange;
  final double rate;
  final double amount;
  final double serviceFee;
  final double balance;
  final String fromName;
  String fromNumber;
  final String? fromNetwork;
  final String toName;
  final String toNumber;
  final String? toNetwork;

  /// Where the customer sends the money, as it was when the exchange was made.
  final PaymentGatewayModel gateway;

  BitTransactionModel({
    required this.id,
    required this.name,
    required this.creation,
    required this.modified,
    required this.exchangeStatus,
    required this.fromExchange,
    required this.toExchange,
    required this.rate,
    required this.amount,
    required this.serviceFee,
    required this.balance,
    required this.fromName,
    required this.fromNumber,
    this.fromNetwork,
    required this.toName,
    required this.toNumber,
    this.toNetwork,
    required this.gateway,
  });

  factory BitTransactionModel.fromJson(Map<String, dynamic> json) =>
      BitTransactionModel(
        id: json["id"],
        name: toText(json["code"]),
        creation: toLocalTime(json["created_at"]),
        modified: toLocalTime(json["updated_at"]),
        exchangeStatus: toText(json["exchange_status"]),
        fromExchange: toText(json["from_exchange"]),
        toExchange: toText(json["to_exchange"]),
        rate: toDouble(json["rate"]),
        amount: toDouble(json["amount"]),
        serviceFee: toDouble(json["service_fee"]),
        balance: toDouble(json["balance"]),
        fromName: toText(json["from_name"]),
        fromNumber: toText(json["from_number"]),
        fromNetwork: textOrNull(json["from_network"]),
        toName: toText(json["to_name"]),
        toNumber: toText(json["to_number"]),
        toNetwork: textOrNull(json["to_network"]),
        gateway: PaymentGatewayModel(
          id: json["payment_gateway_id"] ?? 0,
          paymentType: toText(json["payment_type"]),
          gateway: toText(json["gateway_name"]),
          logo: mediaUrl(json["logo"]),
          number: toText(json["gateway_number"]),
          manualScript: toText(json["manual_script"]),
        ),
      );
}
