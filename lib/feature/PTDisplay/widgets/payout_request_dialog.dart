import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/l10n.dart';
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
    final l10n = context.l10n;
    final format = NumberFormat('#,###');
    return AlertDialog(
      title: Text(l10n.earningsRequestPayout),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.payoutDialogAvailable(format.format(availableBalance)),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            l10n.payoutDialogMin(format.format(minPayoutAmount)),
            style: TextStyle(color: AppColors.gray700),
          ),
          const SizedBox(height: 16),
          Text(l10n.payoutDialogDescription),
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
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await onRequestPayout();
          },
          child: Text(l10n.payoutDialogRequest),
        ),
      ],
    );
  }
}
