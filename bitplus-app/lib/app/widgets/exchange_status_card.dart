import 'package:bitplus/utils/constants/colors.dart';
import 'package:flutter/material.dart';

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
            border: Border.all(color: Colors.grey, width: 0.2),
            borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.only(left: 10, right: 10, bottom: 4, top: 4),
        child: Center(
          child: Text('$status',
              style: TextStyle(
                  fontSize: 15, color: selected ? Colors.white : null)),
        )
        // Add your container customization here
        );
  }
}