import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/object/pt_earnings.dart';

/// Card for one earning ledger entry: booking reference, gross/net amounts,
/// timestamp and the status derived from the live schema columns.
class EarningsTile extends StatelessWidget {
  const EarningsTile({super.key, required this.earning});

  final PTEarnings earning;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: StatusIcon(
          color: earning.status.color,
          icon: earning.status.icon,
        ),
        title: Text(
          'Booking: ${earning.bookingId.substring(0, 8)}...',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Gross: ${NumberFormat('#,###').format(earning.amountCents)} VND',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Net: ${NumberFormat('#,###').format(earning.netAmountCents)} VND',
              style: TextStyle(
                color: AppColors.aquaTeal,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (earning.createdAt != null)
              Text(
                DateFormat('dd/MM/yyyy HH:mm').format(earning.createdAt!),
                style: TextStyle(color: AppColors.gray500, fontSize: 11),
              ),
          ],
        ),
        trailing: StatusChip(
          label: earning.status.displayName,
          color: earning.status.color,
        ),
      ),
    );
  }
}
