import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'catering_service_v2.dart';

class CateringBookingsScreen extends StatefulWidget {
  final bool embedded;

  const CateringBookingsScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<CateringBookingsScreen> createState() => _CateringBookingsScreenState();
}

class _CateringBookingsScreenState extends State<CateringBookingsScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  String role = 'user';
  String currentFilter = 'pending';
  bool isLoading = true;
  List<Map<String, dynamic>> items = [];

  bool get isVendor => role == 'catering';

  @override
  void initState() {
    super.initState();
    _loadRoleAndData();
  }

  Future<void> _loadRoleAndData() async {
    try {
      role = await service.fetchRole();
    } catch (_) {
      role = 'user';
    }
    await _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    items = isVendor
        ? await service.fetchVendorBookings(status: currentFilter)
        : await service.fetchUserBookings();

    if (!mounted) {
      return;
    }

    setState(() => isLoading = false);
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await service.updateBookingStatus(id, status);
      await _loadData();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  String _formattedDate(dynamic raw) {
    if (raw == null) {
      return 'Date not available';
    }

    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) {
      return raw.toString();
    }

    return DateFormat.yMMMMd().format(parsed);
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'accepted':
        return Colors.green;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final listContent = isLoading
        ? const Center(child: CircularProgressIndicator())
        : items.isEmpty
            ? Center(
                child: Text(
                  isVendor ? 'No requests found' : 'No bookings found',
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final status = (item['status'] ?? 'pending').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade300,
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (item['package_name'] ??
                                      item['event_type'] ??
                                      'Catering Package')
                                  .toString(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Event date: ${_formattedDate(item['event_date'])}'),
                            const SizedBox(height: 8),
                            Text('Guests: ${(item['guest_count'] ?? '-').toString()}'),
                            const SizedBox(height: 8),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: _statusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isVendor && status == 'pending') ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _updateStatus(
                                        item['id'].toString(),
                                        'approved',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _updateStatus(
                                        item['id'].toString(),
                                        'rejected',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isVendor) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Pending',
                  selected: currentFilter == 'pending',
                  onTap: () async {
                    setState(() => currentFilter = 'pending');
                    await _loadData();
                  },
                ),
                _FilterChip(
                  label: 'Approved',
                  selected: currentFilter == 'approved',
                  onTap: () async {
                    setState(() => currentFilter = 'approved');
                    await _loadData();
                  },
                ),
                _FilterChip(
                  label: 'Rejected',
                  selected: currentFilter == 'rejected',
                  onTap: () async {
                    setState(() => currentFilter = 'rejected');
                    await _loadData();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Expanded(child: listContent),
      ],
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isVendor ? 'Vendor Requests' : 'My Catering Bookings'),
      ),
      body: body,
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.grey.shade700,
          fontWeight: FontWeight.w700,
        ),
        backgroundColor: Colors.white,
        selectedColor: Theme.of(context).colorScheme.primary,
        side: BorderSide(color: Colors.grey.shade300),
        onSelected: (_) => onTap(),
      ),
    );
  }
}
