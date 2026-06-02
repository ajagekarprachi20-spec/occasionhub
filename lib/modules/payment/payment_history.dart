import 'package:flutter/material.dart';

import 'payment_service.dart';
import 'payment_utils.dart';

class PaymentHistory extends StatefulWidget {
  const PaymentHistory({super.key});

  @override
  State<PaymentHistory> createState() => _PaymentHistoryState();
}

class _PaymentHistoryState extends State<PaymentHistory> {
  final _service = PaymentService();
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> payments = [];
  bool _isLoading = true;
  String _statusFilter = 'all';
  String _sortBy = 'Newest';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final r = await _service.fetchPayments();
    if (!mounted) {
      return;
    }
    setState(() {
      payments = List<Map<String, dynamic>>.from(r);
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = _searchController.text.trim().toLowerCase();
    final filteredPayments = payments.where((payment) {
      final status = (payment['payment_status'] ?? '').toString().toLowerCase();
      final matchesStatus = _statusFilter == 'all' ||
          (_statusFilter == 'pending'
              ? status == 'pending' || status == 'advance_paid'
              : status == _statusFilter);
      final eventName = (payment['event_name'] ?? '').toString().toLowerCase();
      final paymentId = (payment['payment_id'] ?? payment['id'] ?? '').toString().toLowerCase();
      final matchesSearch = searchQuery.isEmpty ||
          eventName.contains(searchQuery) ||
          paymentId.contains(searchQuery);
      return matchesStatus && matchesSearch;
    }).toList();

    switch (_sortBy) {
      case 'Amount: High to Low':
        filteredPayments.sort(
          (a, b) => PaymentUtils.totalFor(b).compareTo(PaymentUtils.totalFor(a)),
        );
        break;
      case 'Amount: Low to High':
        filteredPayments.sort(
          (a, b) => PaymentUtils.totalFor(a).compareTo(PaymentUtils.totalFor(b)),
        );
        break;
      case 'Balance Due':
        filteredPayments.sort(
          (a, b) => PaymentUtils.balanceFor(b).compareTo(PaymentUtils.balanceFor(a)),
        );
        break;
      default:
        filteredPayments.sort((a, b) {
          final aDate = DateTime.tryParse((a['created_at'] ?? '').toString()) ?? DateTime(2000);
          final bDate = DateTime.tryParse((b['created_at'] ?? '').toString()) ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Payment History')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by event or payment id',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: searchQuery.isEmpty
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
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statusChip('all', 'All'),
                  const SizedBox(width: 8),
                  _statusChip('completed', 'Completed'),
                  const SizedBox(width: 8),
                  _statusChip('pending', 'Pending'),
                  const SizedBox(width: 8),
                  _statusChip('advance_paid', 'Part Paid'),
                  const SizedBox(width: 8),
                  _statusChip('refunded', 'Refunded'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _sortBy,
              decoration: const InputDecoration(
                labelText: 'Sort payments',
              ),
              items: const [
                DropdownMenuItem(value: 'Newest', child: Text('Newest')),
                DropdownMenuItem(
                  value: 'Amount: High to Low',
                  child: Text('Amount: High to Low'),
                ),
                DropdownMenuItem(
                  value: 'Amount: Low to High',
                  child: Text('Amount: Low to High'),
                ),
                DropdownMenuItem(
                  value: 'Balance Due',
                  child: Text('Balance Due'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _sortBy = value);
                }
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: filteredPayments.isEmpty
                          ? ListView(
                              children: const [
                                Card(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text('No payments found for this filter.'),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              itemCount: filteredPayments.length,
                              itemBuilder: (_, i) {
                                final p = filteredPayments[i];
                                final total = PaymentUtils.totalFor(p);
                                final advance = PaymentUtils.advanceFor(p);
                                final refund = PaymentUtils.refundFor(p);
                                final balance = PaymentUtils.balanceFor(p);

                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                p['event_name']?.toString() ?? 'Event Payment',
                                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                              ),
                                            ),
                                            Chip(
                                              label: Text((p['payment_status'] ?? 'pending').toString()),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text('Paid on ${PaymentUtils.formatDate(p['created_at'])}'),
                                        if ((p['payment_id'] ?? '').toString().isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Payment ID: ${p['payment_id']}',
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                          ),
                                        const SizedBox(height: 12),
                                        _row('Total amount', PaymentUtils.formatCurrency(total)),
                                        _row('Amount paid', PaymentUtils.formatCurrency(advance)),
                                        _row('Refund', PaymentUtils.formatCurrency(refund)),
                                        _row('Balance due', PaymentUtils.formatCurrency(balance)),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String value, String label) {
    final isSelected = _statusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _statusFilter = value);
      },
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
