import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bill_preview_screen.dart';
import 'payment_service.dart';
import 'payment_utils.dart';

class PaymentMain extends StatefulWidget {
  const PaymentMain({super.key});

  @override
  State<PaymentMain> createState() => _PaymentMainState();
}

class _PaymentMainState extends State<PaymentMain> {
  static const String _upiId = '8799873103@ybl';
  static const String _upiMobile = '8799873103';
  static const String _upiPayeeName = '8799873103';
  static const MethodChannel _upiChannel = MethodChannel('occasionhub/upi');

  final PaymentService _service = PaymentService();
  late Future<Map<String, List<Map<String, dynamic>>>> _dashboardFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
  }

  Future<Map<String, List<Map<String, dynamic>>>> _loadDashboard() async {
    final bookings = await _service.fetchApprovedBookingsForPayment();
    final payments = await _service.fetchPayments();
    return {
      'bookings': bookings,
      'payments': payments,
    };
  }

  Future<void> _refresh() async {
    setState(() => _dashboardFuture = _loadDashboard());
    await _dashboardFuture;
  }

  Future<void> _copyValue(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  Uri _buildUpiUri({
    required Map<String, dynamic> booking,
    required num amount,
    required String paymentLabel,
  }) {
    final eventName =
        (booking['event_name'] ?? booking['package_name'] ?? 'OccasionHub Booking')
            .toString();

    return Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': _upiId,
        'pn': _upiPayeeName,
        'tn': '$paymentLabel for $eventName',
        'am': amount.toStringAsFixed(0),
        'cu': 'INR',
      },
    );
  }

  Future<Map<String, dynamic>> _startVerifiedUpiIntent({
    required Map<String, dynamic> booking,
    required num amount,
    required String paymentLabel,
  }) async {
    if (!Platform.isAndroid) {
      throw Exception('Verified UPI payment is currently supported on Android only.');
    }

    final uri = _buildUpiUri(
      booking: booking,
      amount: amount,
      paymentLabel: paymentLabel,
    );

    final result = await _upiChannel.invokeMethod<dynamic>('startUpiPayment', {
      'uri': uri.toString(),
    });

    if (result is Map) {
      return result.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }

    return <String, dynamic>{};
  }

  Future<void> _recordPayment({
    required Map<String, dynamic> booking,
    required num amount,
    required String paymentMethod,
    required String successMessage,
  }) async {
    try {
      final invoice = await _service.recordBookingPayment(
        booking,
        amountPaid: amount,
        paymentMethod: paymentMethod,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BillPreviewScreen(invoice: invoice),
        ),
      );
      await _refresh();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(
          content: Text(
            'UPI payment succeeded, but saving the receipt failed: $e',
          ),
        ),
      );
    }
  }

  Future<void> _payWithVerifiedUpi({
    required Map<String, dynamic> booking,
    required num amount,
    required String paymentLabel,
  }) async {

    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('$paymentLabel via UPI'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'The app will open a UPI app and wait for the real payment result. Booking success will be shown only after the UPI app returns SUCCESS.',
              ),
              const SizedBox(height: 14),
              _paymentDetailBox('Amount', PaymentUtils.formatCurrency(amount)),
              const SizedBox(height: 8),
              _paymentDetailBox('UPI ID', _upiId),
              const SizedBox(height: 8),
              _paymentDetailBox('Mobile No.', _upiMobile),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _copyValue('UPI ID', _upiId),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy UPI ID'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyValue('Mobile number', _upiMobile),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy Mobile'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Pay Now'),
            ),
          ],
        );
      },
    );

    if (shouldContinue != true) {
      return;
    }

    try {
      final result = await _startVerifiedUpiIntent(
        booking: booking,
        amount: amount,
        paymentLabel: paymentLabel,
      );
      final success = result['success'] == true;
      final status = (result['status'] ?? 'failed').toString().toLowerCase();
      final txnId = (result['txnId'] ?? '').toString().trim();

      if (!mounted) {
        return;
      }

      if (success) {
        final successMessage = paymentLabel == 'Advance Payment'
            ? 'Advance payment successful. Booking successful.'
            : 'Payment successful. Booking successful.';
        final paymentMethod = txnId.isEmpty
            ? 'UPI - $paymentLabel'
            : 'UPI - $paymentLabel - Txn $txnId';
        await _recordPayment(
          booking: booking,
          amount: amount,
          paymentMethod: paymentMethod,
          successMessage: successMessage,
        );
        return;
      }

      final failureMessage = switch (status) {
        'submitted' => 'Payment is still pending in the UPI app. It was not marked successful yet.',
        'cancelled' => 'Payment was cancelled. Booking is not marked paid.',
        _ => 'Payment was not successful. Booking is not marked paid.',
      };

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failureMessage)));
    } on PlatformException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Unable to start UPI payment.')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start UPI payment: $e')),
      );
    }
  }

  Map<String, Map<String, dynamic>> _paymentsByBooking(
    List<Map<String, dynamic>> payments,
  ) {
    final map = <String, Map<String, dynamic>>{};
    for (final payment in payments) {
      final bookingId = (payment['booking_id'] ?? '').toString();
      if (bookingId.isNotEmpty) {
        map[bookingId] = payment;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking & Payment')),
      body: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final bookings = snapshot.data?['bookings'] ?? [];
          final payments = snapshot.data?['payments'] ?? [];
          final paymentsByBooking = _paymentsByBooking(payments);
          final payableBookings =
              bookings.where((booking) {
                final bookingId =
                    (booking['booking_id'] ?? booking['id']).toString();
                final payment = paymentsByBooking[bookingId];
                return payment == null || PaymentUtils.balanceFor(payment) > 0;
              }).toList();

          final totalBooked = bookings.fold<num>(
            0,
            (sum, item) => sum + PaymentUtils.bookingTotalFor(item),
          );
          final amountPaid = payments.fold<num>(
            0,
            (sum, item) => sum + PaymentUtils.recordedAdvanceFor(item),
          );
          final refunds = payments.isNotEmpty
              ? payments.fold<num>(
                  0,
                  (sum, item) => sum + PaymentUtils.refundFor(item),
                )
              : bookings.fold<num>(
                  0,
                  (sum, item) => sum + PaymentUtils.refundForBooking(item),
                );

          num outstanding = 0;
          for (final booking in bookings) {
            final bookingId = (booking['booking_id'] ?? booking['id']).toString();
            final payment = paymentsByBooking[bookingId];
            if (payment == null) {
              final pending =
                  PaymentUtils.bookingTotalFor(booking) -
                  PaymentUtils.refundForBooking(booking);
              if (pending > 0) {
                outstanding += pending;
              }
            } else {
              final pending = PaymentUtils.balanceFor(payment);
              if (pending > 0) {
                outstanding += pending;
              }
            }
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pay using your UPI app',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            'assets/images/upi_qr.png',
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return Container(
                                height: 220,
                                width: double.infinity,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.black12),
                                  color: Colors.grey.shade100,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'UPI scanner image will appear here when assets/images/upi_qr.png is available.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        _amountRow('UPI ID', _upiId),
                        _amountRow('Mobile Number', _upiMobile),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _copyValue('UPI ID', _upiId),
                              icon: const Icon(Icons.copy_outlined),
                              label: const Text('Copy UPI ID'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _copyValue('Mobile number', _upiMobile),
                              icon: const Icon(Icons.copy_outlined),
                              label: const Text('Copy Mobile'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _summaryCard(
                      context,
                      'Total Bookings',
                      PaymentUtils.formatCurrency(totalBooked),
                      Icons.account_balance_wallet_outlined,
                    ),
                    _summaryCard(
                      context,
                      'Amount Paid',
                      PaymentUtils.formatCurrency(amountPaid),
                      Icons.payments_outlined,
                    ),
                    _summaryCard(
                      context,
                      'Refunds',
                      PaymentUtils.formatCurrency(refunds),
                      Icons.keyboard_return_outlined,
                    ),
                    _summaryCard(
                      context,
                      'Outstanding',
                      PaymentUtils.formatCurrency(outstanding),
                      Icons.request_quote_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (payableBookings.isNotEmpty) ...[
                  Card(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: ListTile(
                      leading: const Icon(Icons.verified_outlined),
                      title: const Text('Verified UPI payment flow'),
                      subtitle: Text(
                        'Users pay to $_upiId / $_upiMobile and success is shown only after the UPI app returns a successful payment result.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Approved bookings ready for payment',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...payableBookings.map((booking) {
                    return _bookingPaymentCard(
                      context,
                      booking,
                      paymentsByBooking[
                          (booking['booking_id'] ?? booking['id']).toString()],
                    );
                  }),
                  const SizedBox(height: 12),
                ],
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.history),
                        title: const Text('Payment History'),
                        subtitle: const Text(
                          'Track partial payments, refunds and balances',
                        ),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/payment_history',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: const Text('Bills & PDF Invoices'),
                        subtitle: const Text(
                          'Open printable bills after each successful payment',
                        ),
                        onTap: () => Navigator.pushNamed(context, '/invoice'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _paymentDetailBox(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return SizedBox(
      width: MediaQuery.of(context).size.width > 600
          ? (MediaQuery.of(context).size.width - 52) / 2
          : double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookingPaymentCard(
    BuildContext context,
    Map<String, dynamic> booking,
    Map<String, dynamic>? existingPayment,
  ) {
    final total = PaymentUtils.bookingTotalFor(booking);
    final amountPaid = existingPayment == null
        ? 0
        : PaymentUtils.recordedAdvanceFor(existingPayment);
    final refund = PaymentUtils.refundForBooking(booking);
    final remaining = existingPayment == null
        ? (total - refund).clamp(0, total)
        : PaymentUtils.balanceFor(existingPayment);
    final advanceDue =
        PaymentUtils.advanceDueForBooking(booking).clamp(0, remaining);
    final canPayAdvance = amountPaid <= 0 && advanceDue > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (booking['event_name'] ?? 'Approved Booking').toString(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text('Event date: ${PaymentUtils.formatDate(booking['event_date'])}'),
            const SizedBox(height: 10),
            _amountRow('Total amount', PaymentUtils.formatCurrency(total)),
            _amountRow('Paid so far', PaymentUtils.formatCurrency(amountPaid)),
            if (canPayAdvance)
              _amountRow('Advance due', PaymentUtils.formatCurrency(advanceDue)),
            _amountRow(
              'Remaining balance',
              PaymentUtils.formatCurrency(remaining),
            ),
            const SizedBox(height: 6),
            Text(
              'UPI: $_upiId  |  Mobile: $_upiMobile',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (canPayAdvance)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _payWithVerifiedUpi(
                        booking: booking,
                        amount: advanceDue,
                        paymentLabel: 'Advance Payment',
                      ),
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Pay Advance'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _payWithVerifiedUpi(
                        booking: booking,
                        amount: remaining,
                        paymentLabel: 'Full Payment',
                      ),
                      icon: const Icon(Icons.account_balance_wallet_outlined),
                      label: const Text('Pay Full'),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: remaining <= 0
                      ? null
                      : () => _payWithVerifiedUpi(
                            booking: booking,
                            amount: remaining,
                            paymentLabel: 'Remaining Balance',
                          ),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Pay Remaining'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _amountRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
