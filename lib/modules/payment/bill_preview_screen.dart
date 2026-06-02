import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'payment_utils.dart';

class BillPreviewScreen extends StatelessWidget {
  const BillPreviewScreen({
    super.key,
    required this.invoice,
  });

  final Map<String, dynamic> invoice;

  String _formatCurrency(num? value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(value ?? 0);
  }

  String _formatDate(dynamic rawValue) {
    if (rawValue == null) {
      return '-';
    }

    final parsed = DateTime.tryParse(rawValue.toString());
    if (parsed == null) {
      return rawValue.toString();
    }

    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed.toLocal());
  }

  Future<void> _openPdf(BuildContext context) async {
    final pdfUrl = invoice['pdf_url']?.toString();
    if (pdfUrl == null || pdfUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bill preview is available. Add a pdf_url in the invoice record for direct PDF opening.'),
        ),
      );
      return;
    }

    final uri = Uri.tryParse(pdfUrl);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid PDF URL')),
      );
      return;
    }

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final total = (invoice['total'] as num?) ?? 0;
    final advance = (invoice['advance_paid'] as num?) ?? 0;
    final refund = (invoice['refund_amount'] as num?) ?? 0;
    final balance = (invoice['balance_due'] as num?) ?? (total - advance - refund);
    final refundPercent =
        PaymentUtils.refundPercentForBooking(invoice).toStringAsFixed(0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Preview'),
        actions: [
          IconButton(
            tooltip: 'Open PDF',
            onPressed: () => _openPdf(context),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: 'Print / Save',
            onPressed: () => PaymentUtils.openPdfOrPrintableBill(invoice),
            icon: const Icon(Icons.print_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OccasionHub Event Bill',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text('Invoice ID: ${invoice['invoice_id'] ?? invoice['id'] ?? '-'}'),
                  Text('Payment ID: ${invoice['payment_id'] ?? '-'}'),
                  Text('Generated: ${_formatDate(invoice['created_at'])}'),
                  const Divider(height: 28),
                  _billRow('Customer', invoice['customer_name']?.toString() ?? 'Customer'),
                  _billRow('Vendor', invoice['vendor_name']?.toString() ?? 'Occasion Vendor'),
                  _billRow('Event', invoice['event_name']?.toString() ?? 'Booked Event'),
                  _billRow('Event date', PaymentUtils.formatDate(invoice['event_date'])),
                  _billRow('Refund until', PaymentUtils.formatDate(invoice['refund_until'])),
                  _billRow('Booking ID', invoice['booking_id']?.toString() ?? '-'),
                  _billRow('Module', invoice['module']?.toString() ?? '-'),
                  _billRow('Payment method', invoice['payment_method']?.toString() ?? 'Manual'),
                  _billRow('Status', invoice['payment_status']?.toString() ?? 'completed'),
                  const Divider(height: 28),
                  _billRow('Total amount', _formatCurrency(total)),
                  _billRow('Amount paid', _formatCurrency(advance)),
                  _billRow('Refund ($refundPercent%)', _formatCurrency(refund)),
                  _billRow('Balance due', _formatCurrency(balance), emphasize: true),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => PaymentUtils.openPdfOrPrintableBill(invoice),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Print / Save Bill as PDF'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _billRow(String label, String value, {bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
