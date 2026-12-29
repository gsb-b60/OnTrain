import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/ptEarningsController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_balance_card.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_empty_state.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_section_header.dart';
import 'package:ontrain/feature/PTDisplay/widgets/earnings_tile.dart';
import 'package:ontrain/feature/PTDisplay/widgets/payout_request_dialog.dart';
import 'package:ontrain/feature/PTDisplay/widgets/payout_tile.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

class PTEarningsPage extends StatefulWidget {
  const PTEarningsPage({super.key});

  @override
  State<PTEarningsPage> createState() => _PTEarningsPageState();
}

class _PTEarningsPageState extends State<PTEarningsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PTEarningsController>().fetchEarningsSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Consumer<PTEarningsController>(
        builder: (context, controller, child) {
          if (controller.state == ViewState.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.state == ViewState.error) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    controller.error ?? l10n.earningsError,
                    style: TextStyle(color: AppColors.red),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => controller.fetchEarningsSummary(),
                    child: Text(l10n.commonRetry),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => controller.fetchEarningsSummary(),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 300,
                  floating: false,
                  pinned: true,
                  backgroundColor: AppColors.aquaTeal,
                  flexibleSpace: FlexibleSpaceBar(
                    titlePadding: const EdgeInsetsDirectional.only(
                      start: 20,
                      bottom: 16,
                    ),
                    title: Text(
                      l10n.earningsTitle,
                      style: TextStyle(
                        color: AppColors.light,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: AppGradients.brand,
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 56),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppLayout.detailMaxWidth,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              EarningsBalanceCard(
                                label: l10n.earningsAvailableBalance,
                                amount: controller.availableBalance,
                                color: AppColors.aquaTeal,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: EarningsBalanceCard(
                                      label: l10n.earningsPending,
                                      amount: controller.pendingBalance,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: EarningsBalanceCard(
                                      label: l10n.earningsPaidOut,
                                      amount: controller.paidOutBalance,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    if (controller.availableBalance >=
                        controller.minPayoutAmount)
                      IconButton(
                        icon: const Icon(
                          Icons.account_balance_wallet,
                          color: AppColors.light,
                        ),
                        onPressed: () => _showPayoutDialog(context, controller),
                        tooltip: l10n.earningsRequestPayout,
                      ),
                  ],
                ),
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (controller.availableBalance <
                              controller.minPayoutAmount)
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.orange),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.earningsMinimumHint(
                                        NumberFormat(
                                          '#,###',
                                        ).format(controller.minPayoutAmount),
                                        NumberFormat(
                                          '#,###',
                                        ).format(controller.availableBalance),
                                      ),
                                      style: const TextStyle(
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          EarningsSectionHeader(
                            title: l10n.earningsHistory,
                            count: controller.earningsHistory.length,
                          ),
                          if (controller.earningsHistory.isEmpty)
                            EarningsEmptyState(message: l10n.earningsEmpty)
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: controller.earningsHistory.length,
                              itemBuilder: (context, index) {
                                final earning =
                                    controller.earningsHistory[index];
                                return EarningsTile(earning: earning);
                              },
                            ),
                          const SizedBox(height: 24),
                          EarningsSectionHeader(
                            title: l10n.payoutHistory,
                            count: controller.payoutHistory.length,
                          ),
                          if (controller.payoutHistory.isEmpty)
                            EarningsEmptyState(message: l10n.payoutsEmpty)
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: controller.payoutHistory.length,
                              itemBuilder: (context, index) {
                                final payout = controller.payoutHistory[index];
                                return PayoutTile(payout: payout);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPayoutDialog(
    BuildContext context,
    PTEarningsController controller,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => PayoutRequestDialog(
        availableBalance: controller.availableBalance,
        minPayoutAmount: controller.minPayoutAmount,
        error: controller.state == ViewState.error ? controller.error : null,
        onRequestPayout: () async {
          await controller.requestPayout();
        },
      ),
    );
  }
}
