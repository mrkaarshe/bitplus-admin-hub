import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  StatusBadge({required this.status});

  // Function to get background color based on status
  Color getStatusColor() {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'payment verification':
        return Colors.yellow[700]!;
      case 'completed':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'canceled':
        return Colors.grey;
      case 'refunded':
        return Colors.purple;
      case 'disputed':
        return Colors.brown;
      case 'blocked':
        return Colors.black;
      default:
        return Colors.blueGrey; // Default color for unknown statuses
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 10), // Small padding
      decoration: BoxDecoration(
        color: getStatusColor().withOpacity(0.8),
        borderRadius: BorderRadius.circular(8), // Rounded edges
      ),
      child: Text(
        status,
        style: TextStyle(
          color: Colors.white, // White text for contrast
          fontSize: 10, // Smaller font size
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
