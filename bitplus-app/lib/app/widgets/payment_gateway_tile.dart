import 'package:bitplus/app/data/payment_gateway_model.dart';
import 'package:bitplus/utils/constants/colors.dart';
import 'package:bitplus/utils/constants/image_strings.dart';
import 'package:bitplus/utils/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

/// **Payment Gateway Widget**
class PaymentGatewayTile extends StatelessWidget {
  final PaymentGatewayModel payment;
  final bool isSelected;
  final VoidCallback onTap;
  final double amount;

  const PaymentGatewayTile({
    super.key,
    required this.payment,
    required this.isSelected,
    required this.onTap,
    required this.amount,
  });

  /// The logo set by staff, or the one bundled with the app.
  Widget _logo(double size) {
    final name = payment.gateway.toLowerCase();
    final bundled = Image.asset(
        payment.paymentType == "USDT"
            ? BImages.usdtLogo
            : name.contains("dahab")
                ? BImages.eDahabLogo
                : name.contains("evc")
                    ? BImages.evcLogo
                    : BImages.usdLogo,
        width: size,
        height: size,
        fit: BoxFit.contain);
    if (payment.logo == null) return bundled;
    return Image.network(payment.logo!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => bundled);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Stack(
        children: [
          InkWell(
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? BColors.success.withOpacity(0.8)
                      : Colors.grey.withOpacity(0.2),
                ),
                color: Get.isDarkMode ? BColors.dark : BColors.white,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: BColors.grey.withOpacity(0.1),
                          spreadRadius: 2,
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: ListTile(
                leading: _logo(isSelected ? 50 : 40),
                title: Text(
                  payment.gateway,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isSelected ? BColors.success : null,
                      fontSize: isSelected ? 18 : null),
                ),
                subtitle: Text(
                  payment.instructions(amount),
                  style: TextStyle(fontSize: isSelected ? 15 : null),
                ),
                trailing: IconButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(
                          text: payment.instructions(amount)));
                      showSuccess("copied_to_clipboard_key".tr);
                    },
                    icon: Icon(Iconsax.copy,
                        color: isSelected ? BColors.success : Colors.grey)),
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              top: 2,
              right: 4,
              child: Icon(
                Icons.check_circle,
                color: BColors.success,
                size: 24,
              ),
            ),
        ],
      ),
    );
  }
}
