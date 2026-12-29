import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/object/dispute.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

class DisputePage extends StatefulWidget {
  const DisputePage({super.key});

  @override
  State<DisputePage> createState() => _DisputePageState();
}

class _DisputePageState extends State<DisputePage> {
  Future<List<Dispute>>? _disputesFuture;

  @override
  void initState() {
    super.initState();
    // Fetch after the first frame: fetchDisputes notifies listeners, and doing
    // that during mount would mark the surrounding provider as dirty mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadDisputes();
    });
  }

  void _loadDisputes() {
    setState(() {
      _disputesFuture = context.read<Bookingcontroller>().fetchDisputes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.disputesTitle),
        backgroundColor: AppColors.aquaTeal,
        foregroundColor: AppColors.light,
      ),
      body: ResponsiveContent(
        maxWidth: AppLayout.detailMaxWidth,
        fillHeight: true,
        child: Consumer<Bookingcontroller>(
          builder: (context, controller, child) {
            if (controller.state == ViewState.loading ||
                _disputesFuture == null) {
              return const Center(child: CircularProgressIndicator());
            }

            if (controller.state == ViewState.error) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      controller.error ?? l10n.disputesError,
                      style: TextStyle(color: AppColors.red),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadDisputes,
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              );
            }

            return FutureBuilder<List<Dispute>>(
              future: _disputesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final disputes = snapshot.data ?? [];

                if (disputes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.gavel, size: 64, color: AppColors.gray500),
                        const SizedBox(height: 16),
                        Text(
                          l10n.disputesEmpty,
                          style: TextStyle(
                            color: AppColors.gray700,
                            fontSize: AppSizes.medium,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: disputes.length,
                  itemBuilder: (context, index) {
                    final dispute = disputes[index];
                    return _DisputeTile(dispute: dispute);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _DisputeTile extends StatelessWidget {
  const _DisputeTile({required this.dispute});

  final Dispute dispute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final createdAt = dispute.createdAt;
    final raisedDate = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : l10n.disputeUnknown;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: StatusIcon(
          color: dispute.status.color,
          icon: dispute.status.icon,
        ),
        title: Text(
          l10n.disputeBookingRef(dispute.bookingId.substring(0, 8)),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          l10n.disputeRaised(raisedDate),
          style: TextStyle(color: AppColors.gray500, fontSize: 12),
        ),
        trailing: StatusChip(
          label: dispute.status.label(l10n),
          color: dispute.status.color,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.disputeReasonLabel,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(dispute.reason),
                const SizedBox(height: 16),
                if (dispute.resolutionNotes != null) ...[
                  Text(
                    l10n.disputeResolutionLabel,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(dispute.resolutionNotes!),
                  const SizedBox(height: 16),
                ],
                if (dispute.resolvedAt != null) ...[
                  Text(
                    l10n.disputeResolved(
                      DateFormat(
                        'dd/MM/yyyy HH:mm',
                      ).format(dispute.resolvedAt!),
                    ),
                    style: TextStyle(color: AppColors.gray500, fontSize: 12),
                  ),
                ],
                if (dispute.resolvedBy != null) ...[
                  Text(
                    l10n.disputeResolvedBy('${dispute.resolvedBy}'),
                    style: TextStyle(color: AppColors.gray500, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
