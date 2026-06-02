import 'package:flutter/material.dart';
import '../../models/booking_model.dart';
import '../../services/photography_service.dart';
import '../../widgets/photography_booking_card.dart';

class VendorRequestsScreen extends StatefulWidget {
  const VendorRequestsScreen({super.key});

  @override
  State<VendorRequestsScreen> createState() => _VendorRequestsScreenState();
}

class _VendorRequestsScreenState extends State<VendorRequestsScreen>
    with SingleTickerProviderStateMixin {
  final PhotographyService service = PhotographyService();
  late TabController _tabController;
  List<BookingModel> requests = [];
  bool isLoading = true;
  String currentFilter = 'pending';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) {
          return;
        }

        setState(() {
          currentFilter = switch (_tabController.index) {
            0 => 'pending',
            1 => 'approved',
            _ => 'rejected',
          };
        });

        _load();
      });
    _load();
  }

  Future<void> _load() async {
    setState(() => isLoading = true);

    final fetchedRequests =
        await service.fetchVendorRequests(status: currentFilter);

    if (!mounted) {
      return;
    }

    setState(() {
      requests = fetchedRequests;
      isLoading = false;
    });
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await service.updateBookingStatus(id, status);
      await _load();
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Requests'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : requests.isEmpty
              ? const Center(child: Text('No requests found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    itemBuilder: (context, index) {
                      final request = requests[index];
                      return PhotographyBookingCard(
                        booking: request,
                        actions: request.status == 'pending'
                            ? [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _updateStatus(
                                      request.id,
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
                                      request.id,
                                      'rejected',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                    ),
                                    child: const Text('Reject'),
                                  ),
                                ),
                              ]
                            : const [],
                      );
                    },
                  ),
                ),
    );
  }
}
