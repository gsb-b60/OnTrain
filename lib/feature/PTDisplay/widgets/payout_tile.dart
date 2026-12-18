import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/object/payout.dart';

/// Card for one payout request: amount, bank, request/processing timestamps,
/// any failure reason and the payout status chip.
class PayoutTile extends StatelessWidget {
  const PayoutTile({super.key, required this.payout});

  final Payout payout;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: StatusIcon(
          color: payout.status.color,
          icon: payout.status.icon,
        ),
        title: Text(
          l10n.vndAmount(NumberFormat('#,###').format(payout.amountCents)),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(payout.bankName, style: const TextStyle(fontSize: 12)),
            if (payout.requestedAt != null)
              Text(
                l10n.payoutRequested(
                  DateFormat('dd/MM/yyyy HH:mm').format(payout.requestedAt!),
                ),
                style: TextStyle(color: AppColors.gray500, fontSize: 11),
              ),
            if (payout.processedAt != null)
              Text(
                l10n.payoutProcessed(
                  DateFormat('dd/MM/yyyy HH:mm').format(payout.processedAt!),
                ),
                style: TextStyle(color: AppColors.aquaTeal, fontSize: 11),
              ),
            if (payout.failureReason != null)
              Text(
                l10n.payoutFailed('${payout.failureReason}'),
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
          ],
        ),
        trailing: StatusChip(
          label: payout.status.label(l10n),
          color: payout.status.color,
        ),
      ),
    );
  }
}
