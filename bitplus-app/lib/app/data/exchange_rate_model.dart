import 'package:bitplus/utils/json.dart';

class ExchangeRateModel {
  final String currency;

  /// Service fee percentage charged when the customer receives [currency].
  final double rate;

  const ExchangeRateModel({required this.currency, required this.rate});

  factory ExchangeRateModel.fromJson(Map<String, dynamic> json) =>
      ExchangeRateModel(
          currency: toText(json["currency"]), rate: toDouble(json["rate"]));
}
