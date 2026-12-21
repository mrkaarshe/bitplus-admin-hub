import 'package:bitplus/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';

class ExchangeStatusCard extends StatelessWidget {
  const ExchangeStatusCard(
      {super.key, required this.selected, required this.status});

  final String status;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Ink(
        decoration: BoxDecoration(
            color: selected
                ? BColors.primary
                : Theme.of(context).cardColor,
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant,
                width: 1),
            borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.only(left: 10, right: 10, bottom: 4, top: 4),
        child: Center(
          child: Text(status.tr,
              style: TextStyle(
                  fontSize: 15, color: selected ? Colors.white : null)),
        )
        // Add your container customization here
        );
  }
}