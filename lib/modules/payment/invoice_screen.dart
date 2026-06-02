import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'bill_preview_screen.dart';
import 'payment_service.dart';
import 'payment_utils.dart';

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final _service = PaymentService();
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final r = await _service.fetchInvoices();
    if (!mounted) {
      return;
    }
    setState(() {
      invoices = List<Map<String, dynamic>>.from(r);
      _isLoading = false;
    });
  }

  Future<void> _openPdf(String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Open bill preview to see the printable invoice.')),
      );
      return;
    }

    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) {
      return;
    }

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final visibleInvoices = invoices.where((invoice) {
      if (query.isEmpty) {
        return true;
      }

      final invoiceId = (invoice['invoice_id'] ?? invoice['id'] ?? '').toString().toLowerCase();
      final paymentId = (invoice['payment_id'] ?? '').toString().toLowerCase();
      final eventName = (invoice['event_name'] ?? '').toString().toLowerCase();
      return invoiceId.contains(query) || paymentId.contains(query) || eventName.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Bills & Invoices')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: visibleInvoices.isEmpty
                    ? ListView(
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Search invoice, payment or event',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('No bills generated yet.'),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        itemCount: visibleInvoices.length + 1,
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TextField(
                                controller: _searchController,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: 'Search invoice, payment or event',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: query.isEmpty
                                      ? null
                                      : IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(Icons.close_rounded),
                                        ),
                                ),
                              ),
                            );
                          }

                          final inv = visibleInvoices[i - 1];
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.receipt_long_outlined),
                              title: Text('Invoice ${inv['invoice_id'] ?? inv['id'] ?? ''}'),
                              subtitle: Text(
                                'Payment: ${inv['payment_id'] ?? '-'}\n'
                                'Event: ${inv['event_name'] ?? 'Booked Event'}\n'
                                'Created: ${PaymentUtils.formatDate(inv['created_at'])}',
                              ),
                              isThreeLine: true,
                              trailing: Wrap(
                                spacing: 8,
                                children: [
                                  IconButton(
                                    tooltip: 'Preview Bill',
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => BillPreviewScreen(invoice: inv),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.visibility_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Open PDF',
                                    onPressed: () => _openPdf(inv['pdf_url']?.toString()),
                                    icon: const Icon(Icons.picture_as_pdf_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Print / Save',
                                    onPressed: () => PaymentUtils.openPdfOrPrintableBill(inv),
                                    icon: const Icon(Icons.print_outlined),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}
