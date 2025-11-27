import 'package:flutter/material.dart';

class AppSnackBars {
  const AppSnackBars._();

  static SnackBar success(String message) {
    return _base(
      message: message,
      icon: Icons.check_circle_outline,
      backgroundColor: Colors.brown.shade700,
    );
  }

  static SnackBar error(String message) {
    return _base(
      message: message,
      icon: Icons.error_outline,
      backgroundColor: Colors.brown.shade800,
    );
  }

  static SnackBar info(String message) {
    return _base(
      message: message,
      icon: Icons.info_outline,
      backgroundColor: Colors.brown.shade500,
    );
  }

  static SnackBar _base({
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    return SnackBar(
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      duration: const Duration(seconds: 3),
    );
  }
}
