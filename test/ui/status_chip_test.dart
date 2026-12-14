import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('StatusChip', () {
    testWidgets('renders the label tinted with the status colour', (
      tester,
    ) async {
      await _pump(
        tester,
        const StatusChip(label: 'Completed', color: AppColors.aquaTeal),
      );

      expect(find.text('Completed'), findsOneWidget);

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(StatusChip),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.aquaTeal.withValues(alpha: 0.12));
      expect((decoration.border! as Border).top.color, AppColors.aquaTeal);
    });

    testWidgets('draws a dot when no icon is given', (tester) async {
      await _pump(
        tester,
        const StatusChip(label: 'Open', color: AppColors.warning),
      );

      expect(find.byIcon(Icons.circle), findsOneWidget);
    });

    testWidgets('uses a custom icon when one is given', (tester) async {
      await _pump(
        tester,
        const StatusChip(
          label: 'Released',
          color: AppColors.aquaTeal,
          icon: Icons.check_circle,
        ),
      );

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.circle), findsNothing);
    });
  });

  group('StatusIcon', () {
    testWidgets('renders the glyph on a tinted circle', (tester) async {
      await _pump(
        tester,
        const StatusIcon(color: AppColors.success, icon: Icons.check_circle),
      );

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundColor, AppColors.success.withValues(alpha: 0.12));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group('status labels live on the enums', () {
    // Every status label is rendered by StatusChip from the enum's
    // displayName. These tests keep the text single-sourced: a widget must
    // never hard-code a second copy.
    test('booking statuses have unique, non-empty labels', () {
      _expectUniqueLabels(BookingStatus.values.map((e) => e.displayName));
      expect(BookingStatus.pending.displayName, 'Pending');
      expect(BookingStatus.confirmed.displayName, 'Confirmed');
      expect(BookingStatus.inProgress.displayName, 'In Progress');
      expect(BookingStatus.completed.displayName, 'Completed');
      expect(
        BookingStatus.cancelledByClient.displayName,
        'Cancelled by Client',
      );
      expect(BookingStatus.cancelledByPt.displayName, 'Cancelled by PT');
      expect(BookingStatus.noShowClient.displayName, 'No Show (Client)');
      expect(BookingStatus.noShowPt.displayName, 'No Show (PT)');
      expect(BookingStatus.refunded.displayName, 'Refunded');
      expect(BookingStatus.disputed.displayName, 'Disputed');
      expect(BookingStatus.expired.displayName, 'Expired');
    });

    test('dispute statuses have unique, non-empty labels', () {
      _expectUniqueLabels(DisputeStatus.values.map((e) => e.displayName));
      expect(DisputeStatus.open.displayName, 'Open');
      expect(DisputeStatus.resolvedClient.displayName, 'Resolved (Client)');
      expect(DisputeStatus.resolvedPt.displayName, 'Resolved (PT)');
      expect(DisputeStatus.resolvedSplit.displayName, 'Resolved (Split)');
      expect(DisputeStatus.refunded.displayName, 'Refunded');
    });

    test('earning statuses have unique, non-empty labels', () {
      _expectUniqueLabels(EarningsStatus.values.map((e) => e.displayName));
      expect(EarningsStatus.pending.displayName, 'Pending');
      expect(EarningsStatus.released.displayName, 'Released');
      expect(EarningsStatus.paidOut.displayName, 'Paid Out');
    });

    test('payout statuses have unique, non-empty labels', () {
      _expectUniqueLabels(PayoutStatus.values.map((e) => e.displayName));
      expect(PayoutStatus.pending.displayName, 'Pending');
      expect(PayoutStatus.processing.displayName, 'Processing');
      expect(PayoutStatus.completed.displayName, 'Completed');
      expect(PayoutStatus.failed.displayName, 'Failed');
      expect(PayoutStatus.cancelled.displayName, 'Cancelled');
    });
  });

  group('status colours', () {
    test('bookings map terminal failure states to red or grey', () {
      expect(BookingStatus.completed.color, AppColors.aquaTeal);
      expect(BookingStatus.cancelledByClient.color, AppColors.gray500);
      expect(BookingStatus.noShowClient.color, AppColors.red);
      expect(BookingStatus.pending.color, AppColors.warning);
      expect(BookingStatus.refunded.color, AppColors.success);
    });

    test('disputes, earnings and payouts keep their semantic tone', () {
      expect(DisputeStatus.open.color, AppColors.warning);
      expect(DisputeStatus.resolvedClient.color, AppColors.success);
      expect(EarningsStatus.paidOut.color, AppColors.success);
      expect(PayoutStatus.failed.color, AppColors.red);
      expect(PayoutStatus.completed.icon, Icons.check_circle);
      expect(EarningsStatus.paidOut.icon, Icons.account_balance_wallet);
    });
  });
}

void _expectUniqueLabels(Iterable<String> labels) {
  final values = labels.toList();
  expect(values, isNotEmpty);
  expect(
    values.every((label) => label.trim().isNotEmpty),
    isTrue,
    reason: 'every status needs a label: $values',
  );
  expect(
    values.toSet().length,
    values.length,
    reason: 'status labels must be unique: $values',
  );
}
