import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// Confirmation dialog for requesting a payout of the full available balance.
///
/// The dialog only presents the amounts and actions; [onRequestPayout] runs
/// the controller call after the dialog closes.
class PayoutRequestDialog extends StatelessWidget {
  const PayoutRequestDialog({
    super.key,
    required this.availableBalance,
    required this.minPayoutAmount,
    this.error,
    required this.onRequestPayout,
  });

  final int availableBalance;
  final int minPayoutAmount;
  final String? error;
  final Future<void> Function() onRequestPayout;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request Payout'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available: ${NumberFormat('#,###').format(availableBalance)} VND',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            'Min: ${NumberFormat('#,###').format(minPayoutAmount)} VND',
            style: TextStyle(color: AppColors.gray700),
          ),
          const SizedBox(height: 16),
          const Text(
            'The full available balance will be requested and paid to the '
            'bank account saved in your PT profile.',
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await onRequestPayout();
          },
          child: const Text('Request'),
        ),
      ],
    );
  }
}
