import 'package:bitplus/app/data/bit_transaction_model.dart';
import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/app/data/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

PaymentGatewayModel gateway(String script, {String type = 'USD'}) =>
    PaymentGatewayModel(
        id: 1,
        paymentType: type,
        gateway: 'EVC Plus',
        number: '0610000001',
        manualScript: script);

void main() {
  test('reads a transaction as the Go API sends it', () {
    final t = BitTransactionModel.fromJson({
      'id': 7,
      'code': 'BTR-20-12-26-0007',
      'user_id': 3,
      'from_exchange': 'USD',
      'to_exchange': 'USDT',
      'amount': '100',
      'rate': '2',
      'service_fee': '2',
      'balance': '98',
      'from_name': 'EVC Plus',
      'from_number': '252610000002',
      'from_network': '',
      'to_name': 'TRC20 / USDT',
      'to_number': 'TWallet',
      'to_network': '',
      'payment_gateway_id': null, // the gateway was deleted later
      'gateway_name': 'EVC Plus',
      'gateway_number': '0610000001',
      'manual_script': '*712*0610000001*{amount}#',
      'logo': '',
      'payment_type': 'USD',
      'exchange_status': 'Pending',
      'created_at': '2026-12-20T06:00:00.123456+03:00',
      'updated_at': '2026-12-20T06:00:00.123456+03:00',
    });
    expect(t.amount, 100.0);
    expect(t.balance, 98.0);
    expect(t.gateway.logo, isNull);
    expect(t.gateway.instructions(t.amount), '*712*0610000001*100#');
    expect(t.creation.toUtc().hour, 3);
  });

  test('an unset wallet is null, not empty', () {
    final u = UserProfile.fromJson(
        {'full_name': 'A B', 'phone': '252610000002', 'usdt_token': ''});
    expect(u.usdtToken, isNull);
    expect(u.evcNumber, isNull);
  });

  test('payment amounts are never rounded', () {
    final g = gateway('*712*{number}*{amount}#');
    expect(g.instructions(10), '*712*0610000001*10#');
    expect(g.instructions(10.5), '*712*0610000001*10.50#');
    expect(g.canDial(10), isTrue);
    expect(g.canDial(10.5), isFalse);
  });

  test('old "\$" scripts still work, and a wallet shows its address', () {
    expect(gateway(r'*712*061*$#').instructions(25), '*712*061*25#');
    final usdt = gateway('', type: 'USDT');
    expect(usdt.instructions(25), '0610000001');
    expect(usdt.canDial(25), isFalse);
  });
}
