import 'package:bitplus/utils/json.dart';

class PaymentGatewayModel {
  final int id;

  /// Currency the customer pays in: USD or USDT.
  final String paymentType;
  final String gateway;
  final String? logo;
  final String number;
  final String manualScript;

  const PaymentGatewayModel({
    required this.id,
    required this.paymentType,
    required this.gateway,
    this.logo,
    required this.number,
    required this.manualScript,
  });

  factory PaymentGatewayModel.fromJson(Map<String, dynamic> json) =>
      PaymentGatewayModel(
        id: json["id"],
        paymentType: toText(json["payment_type"]),
        gateway: toText(json["gateway"]),
        logo: mediaUrl(json["logo"]),
        number: toText(json["number"]),
        manualScript: toText(json["manual_script"]),
      );

  /// "10" for whole amounts, "10.50" otherwise: never rounded.
  static String formatAmount(double amount) => amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);

  /// What the customer dials or copies to pay [amount]: the dial script, or
  /// the number / wallet address when there is no script. "$" is the amount
  /// placeholder of scripts carried over from the old system.
  String instructions(double amount) {
    if (manualScript.trim().isEmpty) return number;
    return manualScript
        .replaceAll(RegExp(r'\{amount\}|\$'), formatAmount(amount))
        .replaceAll('{number}', number);
  }

  /// Whether the instructions can be opened in the phone dialer. Dial codes
  /// cannot carry a decimal point, so those amounts are entered by hand.
  bool canDial(double amount) =>
      paymentType == 'USD' &&
      RegExp(r'^[0-9*#+]+$').hasMatch(instructions(amount));
}
