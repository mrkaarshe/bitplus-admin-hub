import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  StatusBadge({required this.status});

  // Function to get background color based on status
  Color getStatusColor() {
    switch (status.toLowerCase()) {
      case 'pending':
        return Color(0xFFB45309);
      case 'processing':
        return Color(0xFF1D5FBF);
      case 'payment verification':
        return Color(0xFF80630A);
      case 'completed':
        return Color(0xFF2E7D32);
      case 'failed':
        return Color(0xFFC62828);
      case 'canceled':
        return Color(0xFF616773);
      case 'refunded':
        return Colors.purple;
      case 'disputed':
        return Colors.brown;
      case 'blocked':
        return Color(0xFF4A4E57);
      default:
        return Colors.blueGrey; // Default color for unknown statuses
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 10), // Small padding
      decoration: BoxDecoration(
        color: getStatusColor(),
        borderRadius: BorderRadius.circular(8), // Rounded edges
      ),
      child: Text(
        status.tr,
        style: TextStyle(
          color: Colors.white, // White text for contrast
          fontSize: 10, // Smaller font size
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
