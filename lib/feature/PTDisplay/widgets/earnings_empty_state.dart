import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// Centered placeholder shown when an earnings history section has no rows.
class EarningsEmptyState extends StatelessWidget {
  const EarningsEmptyState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(
          message,
          style: TextStyle(color: AppColors.gray500, fontSize: 16),
        ),
      ),
    );
  }
}
