import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:occasionhub/modules/hall/screens/user_booking_status_screen.dart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/hall_model.dart';
import '../services/hall_service.dart';
import 'add_hall_screen.dart';
import 'booking_requests_screen.dart';
import 'hall_details_screen.dart';

class HallListScreen extends StatefulWidget {
  const HallListScreen({super.key});

  @override
  State<HallListScreen> createState() => _HallListScreenState();
}

class _HallListScreenState extends State<HallListScreen> {
  final HallService service = HallService();
  final TextEditingController _searchController = TextEditingController();

  List<HallModel> _allHalls = [];
  bool _isLoading = true;
  String role = 'user';
  String _selectedLocation = 'All';
  String _paymentSort = 'Newest';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadPage();
  }

  Future<void> _loadPage() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      _getRole(),
      service.fetchHalls(),
    ]);

    if (!mounted) {
      return;
    }

    setState(() {
      _allHalls = List<HallModel>.from(results[1] as List<HallModel>);
      _isLoading = false;
    });
  }

  Future<String> _getRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return 'user';
    }

    final data = await Supabase.instance.client
        .from('users')
        .select('role')
        .eq('id', user.uid)
        .single();

    role = (data['role'] ?? 'user').toString();
    return role;
  }

  List<String> get _locations {
    final values = _allHalls
        .map((hall) => hall.location.trim())
        .where((location) => location.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['All', ...values];
  }

  List<HallModel> get _visibleHalls {
    final halls = _allHalls.where((hall) {
      final matchesQuery = _searchQuery.isEmpty ||
          hall.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          hall.location.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesLocation =
          _selectedLocation == 'All' || hall.location == _selectedLocation;
      return matchesQuery && matchesLocation;
    }).toList();

    switch (_paymentSort) {
      case 'Price: Low to High':
        halls.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Price: High to Low':
        halls.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Capacity':
        halls.sort((a, b) => b.capacity.compareTo(a.capacity));
        break;
      default:
        break;
    }

    return halls;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleHalls = _visibleHalls;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Halls'),
        actions: [
          if (role == 'hall')
            IconButton(
              icon: const Icon(Icons.add_business),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddHallScreen()),
                );
                await _loadPage();
              },
            ),
          if (role == 'user')
            IconButton(
              icon: const Icon(Icons.book),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BookingScreen()),
                );
              },
            ),
          if (role == 'hall')
            IconButton(
              icon: const Icon(Icons.notifications),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BookingRequestsScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPage,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() => _searchQuery = value.trim());
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by hall name or location',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedLocation,
                          decoration: const InputDecoration(
                            labelText: 'Location',
                          ),
                          items: _locations
                              .map(
                                (location) => DropdownMenuItem(
                                  value: location,
                                  child: Text(location),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedLocation = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _paymentSort,
                          decoration: const InputDecoration(
                            labelText: 'Sort',
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Newest', child: Text('Newest')),
                            DropdownMenuItem(
                              value: 'Price: Low to High',
                              child: Text('Price: Low to High'),
                            ),
                            DropdownMenuItem(
                              value: 'Price: High to Low',
                              child: Text('Price: High to Low'),
                            ),
                            DropdownMenuItem(value: 'Capacity', child: Text('Capacity')),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _paymentSort = value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${visibleHalls.length} hall(s) found',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  if (visibleHalls.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No halls match the selected search and filter.'),
                      ),
                    )
                  else
                    ...visibleHalls.map((hall) => _HallListCard(hall: hall)),
                ],
              ),
            ),
    );
  }
}

class _HallListCard extends StatelessWidget {
  const _HallListCard({required this.hall});

  final HallModel hall;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HallDetailsScreen(hall: hall),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                hall.imageUrl,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hall.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(hall.location),
                  const SizedBox(height: 6),
                  Text('?${hall.price.toStringAsFixed(0)} • ${hall.capacity} people'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
