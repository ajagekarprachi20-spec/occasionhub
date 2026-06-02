import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'payment_utils.dart';

class PaymentService {
  PaymentService({SupabaseClient? client})
      : supabase = client ?? Supabase.instance.client;

  final SupabaseClient supabase;
  final Uuid _uuid = const Uuid();

  firebase.User? get user => firebase.FirebaseAuth.instance.currentUser;

  Future<List<Map<String, dynamic>>> fetchApprovedBookingsForPayment() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    final bookings = <Map<String, dynamic>>[];
    bookings.addAll(await _fetchCateringApprovedBookings(currentUser.uid));
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'hall_requests',
        bookingUserColumn: 'user_uid',
        bookingVendorColumn: 'vendor_uid',
        bookingItemIdColumn: 'hall_id',
        itemTable: 'halls',
        itemNameColumn: 'name',
        itemPriceColumn: 'price',
        module: 'hall',
        vendorLabel: 'Hall Vendor',
        bookingNameColumn: 'hall_name',
      ),
    );
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'decoration_requests',
        bookingUserColumn: 'user_uid',
        bookingVendorColumn: 'vendor_uid',
        bookingItemIdColumn: 'decoration_id',
        itemTable: 'decorations',
        itemNameColumn: 'title',
        itemPriceColumn: 'price',
        module: 'decoration',
        vendorLabel: 'Decoration Vendor',
        bookingNameColumn: 'decoration_name',
      ),
    );
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'photography_requests',
        bookingUserColumn: 'user_id',
        bookingVendorColumn: 'vendor_id',
        bookingItemIdColumn: 'photography_id',
        itemTable: 'photographs',
        itemNameColumn: 'title',
        itemPriceColumn: 'price',
        module: 'photography',
        vendorLabel: 'Photography Vendor',
        bookingNameColumn: 'photography_title',
      ),
    );
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'makeup_bookings',
        bookingUserColumn: 'user_id',
        bookingVendorColumn: 'vendor_id',
        bookingItemIdColumn: 'package_id',
        itemTable: 'makeup_packages',
        itemNameColumn: 'title',
        itemPriceColumn: 'price',
        module: 'makeup',
        vendorLabel: 'Makeup Vendor',
      ),
    );
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'mehendi_bookings',
        bookingUserColumn: 'user_id',
        bookingVendorColumn: 'vendor_id',
        bookingItemIdColumn: 'package_id',
        itemTable: 'mehendi_packages',
        itemNameColumn: 'title',
        itemPriceColumn: 'price',
        module: 'mehendi',
        vendorLabel: 'Mehendi Vendor',
      ),
    );
    bookings.addAll(
      await _fetchGenericApprovedBookings(
        userId: currentUser.uid,
        bookingTable: 'dj_bookings',
        bookingUserColumn: 'user_id',
        bookingVendorColumn: 'vendor_id',
        bookingItemIdColumn: 'package_id',
        itemTable: 'dj_packages',
        itemNameColumn: 'title',
        itemPriceColumn: 'price',
        module: 'dj',
        vendorLabel: 'DJ Vendor',
      ),
    );

    bookings.sort((a, b) {
      final aDate =
          DateTime.tryParse((a['event_date'] ?? '').toString()) ?? DateTime(2000);
      final bDate =
          DateTime.tryParse((b['event_date'] ?? '').toString()) ?? DateTime(2000);
      return bDate.compareTo(aDate);
    });

    return bookings;
  }

  Future<List<Map<String, dynamic>>> fetchPayments() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    return _fetchUserRows(
      table: 'payments',
      userId: currentUser.uid,
    );
  }

  Future<List<Map<String, dynamic>>> fetchInvoices() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    return _fetchUserRows(
      table: 'invoices',
      userId: currentUser.uid,
    );
  }

  Future<Map<String, dynamic>> recordManualAdvancePayment(
    Map<String, dynamic> booking, {
    double advancePercent = 25,
  }) async {
    final total = PaymentUtils.bookingTotalFor(booking);
    if (total <= 0) {
      throw Exception(
        'Unable to calculate the booking total. Please update the package price or run the Supabase SQL migration first.',
      );
    }

    final advance = PaymentUtils.percentAmount(total, advancePercent);
    return recordBookingPayment(
      booking,
      amountPaid: advance,
      paymentMethod: 'Manual / Offline Advance',
    );
  }

  Future<Map<String, dynamic>> recordBookingPayment(
    Map<String, dynamic> booking, {
    required num amountPaid,
    String paymentMethod = 'UPI',
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final bookingId = (booking['booking_id'] ?? booking['id']).toString();
    if (bookingId.isEmpty) {
      throw Exception('Booking not found');
    }

    final total = PaymentUtils.bookingTotalFor(booking);
    if (total <= 0) {
      throw Exception(
        'Unable to calculate the booking total. Please update the package price or run the Supabase SQL migration first.',
      );
    }

    if (amountPaid <= 0) {
      throw Exception('Payment amount must be greater than zero');
    }

    final existingPayment = await _findExistingPayment(
      bookingId: bookingId,
      userId: currentUser.uid,
    );
    final existingInvoice = await _findExistingInvoice(
      bookingId: bookingId,
      userId: currentUser.uid,
    );

    final advancePercent = PaymentUtils.advancePercentForBooking(booking);
    final refund = PaymentUtils.refundForBooking(booking);
    final maxPayable = total - refund;
    final currentPaid =
        existingPayment == null
            ? 0
            : PaymentUtils.recordedAdvanceFor(existingPayment);
    final updatedPaid = (currentPaid + amountPaid).clamp(0, maxPayable);
    final balance = maxPayable - updatedPaid;
    final now = DateTime.now().toIso8601String();
    final eventDate =
        DateTime.tryParse((booking['event_date'] ?? '').toString());
    final refundUntil =
        eventDate?.subtract(const Duration(days: 7)).toIso8601String();
    final paymentId =
        (existingPayment?['payment_id'] ?? '').toString().isNotEmpty
            ? existingPayment!['payment_id'].toString()
            : _uuid.v4();
    final invoiceId =
        (existingInvoice?['invoice_id'] ?? '').toString().isNotEmpty
            ? existingInvoice!['invoice_id'].toString()
            : _uuid.v4();
    final paymentStatus = balance <= 0 ? 'completed' : 'advance_paid';

    final payment = {
      'payment_id': paymentId,
      'booking_id': bookingId,
      'booking_table': booking['booking_table'] ?? 'catering_bookings',
      'module': booking['module'] ?? 'catering',
      'user_id': currentUser.uid,
      'vendor_id': booking['vendor_id'],
      'customer_name':
          booking['customer_name'] ?? currentUser.email ?? 'Customer',
      'vendor_name': booking['vendor_name'] ?? 'OccasionHub Vendor',
      'event_name':
          booking['event_name'] ?? booking['package_name'] ?? 'Booked Event',
      'event_date': booking['event_date'],
      'total': total,
      'advance_percent': advancePercent,
      'advance_paid': updatedPaid,
      'refund_percent': PaymentUtils.refundPercentForBooking(booking),
      'refund_amount': refund,
      'refund_until': booking['refund_until'] ?? refundUntil,
      'balance_due': balance,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'created_at': now,
    };

    final paymentPayloads = [
      payment,
      Map<String, dynamic>.from(payment)..remove('refund_until'),
      {
        'payment_id': paymentId,
        'booking_id': bookingId,
        'module': booking['module'] ?? 'catering',
        'user_id': currentUser.uid,
        'vendor_id': booking['vendor_id'],
        'event_name':
            booking['event_name'] ?? booking['package_name'] ?? 'Booked Event',
        'event_date': booking['event_date'],
        'total': total,
        'advance_paid': updatedPaid,
        'balance_due': balance,
        'payment_status': paymentStatus,
        'created_at': now,
      },
    ];

    if (existingPayment == null) {
      await _insertWithFallbacks(
        table: 'payments',
        payloads: paymentPayloads,
        failureHint:
            'Unable to save the payment. Run backend/supabase_catering_payment.sql in Supabase to create or upgrade the payments table.',
      );
    } else {
      await _updateWithFallbacks(
        table: 'payments',
        matchColumn: 'payment_id',
        matchValue: paymentId,
        payloads: paymentPayloads,
        failureHint:
            'Unable to update the payment. Run backend/supabase_catering_payment.sql in Supabase to create or upgrade the payments table.',
      );
    }

    final invoice = {
      ...payment,
      'invoice_id': invoiceId,
      'payment_id': paymentId,
      'created_at': now,
    };

    final invoicePayloads = [
      invoice,
      Map<String, dynamic>.from(invoice)..remove('refund_until'),
      {
        'invoice_id': invoiceId,
        'payment_id': paymentId,
        'booking_id': bookingId,
        'module': booking['module'] ?? 'catering',
        'user_id': currentUser.uid,
        'vendor_id': booking['vendor_id'],
        'event_name':
            booking['event_name'] ?? booking['package_name'] ?? 'Booked Event',
        'event_date': booking['event_date'],
        'total': total,
        'advance_paid': updatedPaid,
        'balance_due': balance,
        'payment_status': paymentStatus,
        'created_at': now,
      },
    ];

    if (existingInvoice == null) {
      await _insertWithFallbacks(
        table: 'invoices',
        payloads: invoicePayloads,
        failureHint:
            'Unable to save the invoice. Run backend/supabase_catering_payment.sql in Supabase to create or upgrade the invoices table.',
      );
    } else {
      await _updateWithFallbacks(
        table: 'invoices',
        matchColumn: 'invoice_id',
        matchValue: invoiceId,
        payloads: invoicePayloads,
        failureHint:
            'Unable to update the invoice. Run backend/supabase_catering_payment.sql in Supabase to create or upgrade the invoices table.',
      );
    }

    return invoice;
  }

  Future<List<Map<String, dynamic>>> _fetchCateringApprovedBookings(
    String userId,
  ) async {
    try {
      final bookings = await _fetchRows(
        table: 'catering_bookings',
        filters: {
          'user_id': userId,
          'status': 'approved',
        },
        orderColumn: 'event_date',
      );

      final enriched = <Map<String, dynamic>>[];
      for (final booking in bookings) {
        final total = await _totalForCateringBooking(booking);
        final advancePercent =
            PaymentUtils.advancePercentForBooking(booking);
        final advance = PaymentUtils.percentAmount(total, advancePercent);
        final refund = PaymentUtils.refundForBooking({
          ...booking,
          'total': total,
        });

        enriched.add({
          ...booking,
          'booking_id': booking['id'],
          'booking_table': 'catering_bookings',
          'module': 'catering',
          'event_name': booking['package_name'] ?? 'Catering Booking',
          'customer_name': user?.email ?? 'Customer',
          'vendor_name': booking['vendor_name'] ?? 'Catering Vendor',
          'total': total,
          'advance_percent': advancePercent,
          'advance_due': advance,
          'advance_paid': 0,
          'refund_percent': PaymentUtils.refundPercentForBooking(booking),
          'refund_amount': refund,
          'balance_due': total - advance - refund,
          'payment_status': 'pending',
        });
      }

      return enriched;
    } catch (e) {
      print('Catering fetch error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchGenericApprovedBookings({
    required String userId,
    required String bookingTable,
    required String bookingUserColumn,
    required String bookingVendorColumn,
    required String bookingItemIdColumn,
    required String itemTable,
    required String itemNameColumn,
    required String itemPriceColumn,
    required String module,
    required String vendorLabel,
    String? bookingNameColumn,
  }) async {
    try {
      final bookings = await _fetchRows(
        table: bookingTable,
        filters: {
          bookingUserColumn: userId,
          'status': 'approved',
        },
        orderColumn: 'event_date',
      );

      final enriched = <Map<String, dynamic>>[];
      final itemCache = <String, Map<String, dynamic>?>{};

      for (final booking in bookings) {
        final itemId = (booking[bookingItemIdColumn] ?? '').toString();
        Map<String, dynamic>? item;
        if (itemId.isNotEmpty) {
          item = itemCache[itemId];
          item ??= await _fetchItemDetails(
            table: itemTable,
            id: itemId,
            nameColumn: itemNameColumn,
            priceColumn: itemPriceColumn,
          );
          itemCache[itemId] = item;
        }

        final total = PaymentUtils.bookingTotalFor({
          ...booking,
          'total': item?[itemPriceColumn],
          'price': item?[itemPriceColumn],
        });
        final advancePercent = PaymentUtils.advancePercentForBooking(booking);
        final advance = PaymentUtils.percentAmount(total, advancePercent);
        final refund = PaymentUtils.refundForBooking({
          ...booking,
          'total': total,
        });
        final eventName = _firstNonEmpty(
              bookingNameColumn == null ? null : booking[bookingNameColumn],
              item?[itemNameColumn],
              '${_capitalize(module)} Booking',
            ) ??
            '${_capitalize(module)} Booking';

        enriched.add({
          ...booking,
          'booking_id': booking['id'],
          'booking_table': bookingTable,
          'module': module,
          'vendor_id': booking[bookingVendorColumn] ?? booking['vendor_id'],
          'user_id': booking[bookingUserColumn] ?? booking['user_id'],
          'event_name': eventName,
          'customer_name': user?.email ?? 'Customer',
          'vendor_name': booking['vendor_name'] ?? vendorLabel,
          'total': total,
          'advance_percent': advancePercent,
          'advance_due': advance,
          'advance_paid': 0,
          'refund_percent': PaymentUtils.refundPercentForBooking(booking),
          'refund_amount': refund,
          'balance_due': total - advance - refund,
          'payment_status': 'pending',
        });
      }

      return enriched;
    } catch (e) {
      print('$bookingTable payment fetch error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> _fetchItemDetails({
    required String table,
    required String id,
    required String nameColumn,
    required String priceColumn,
  }) async {
    try {
      final response = await supabase
          .from(table)
          .select('$nameColumn,$priceColumn')
          .eq('id', id)
          .maybeSingle();
      return response == null ? null : Map<String, dynamic>.from(response);
    } catch (_) {
      return null;
    }
  }

  Future<num> _totalForCateringBooking(Map<String, dynamic> booking) async {
    final direct = PaymentUtils.bookingTotalFor(booking);
    if (direct > 0) {
      return direct;
    }

    final packageId = (booking['package_id'] ?? '').toString();
    if (packageId.isEmpty) {
      return 0;
    }

    try {
      final package = await supabase
          .from('catering_packages')
          .select('price')
          .eq('id', packageId)
          .maybeSingle();

      return PaymentUtils.bookingTotalFor({
        ...booking,
        'total': package?['price'],
      });
    } catch (e) {
      print('Package fetch error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchUserRows({
    required String table,
    required String userId,
  }) async {
    try {
      return await _fetchRows(
        table: table,
        filters: {'user_id': userId},
        orderColumn: 'created_at',
      );
    } catch (e) {
      print('$table fetch error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchRows({
    required String table,
    required Map<String, dynamic> filters,
    String? orderColumn,
  }) async {
    dynamic response;

    try {
      dynamic query = supabase.from(table).select();
      filters.forEach((key, value) {
        query = query.eq(key, value);
      });
      if (orderColumn != null && orderColumn.isNotEmpty) {
        query = query.order(orderColumn, ascending: false);
      }
      response = await query;
    } catch (_) {
      dynamic query = supabase.from(table).select();
      filters.forEach((key, value) {
        query = query.eq(key, value);
      });
      response = await query;
    }

    return (response as List)
        .map((row) => _normalizeRow(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Map<String, dynamic> _normalizeRow(Map<String, dynamic> row) {
    final normalized = Map<String, dynamic>.from(row);

    if ((normalized['vendor_id']?.toString().trim() ?? '').isEmpty &&
        normalized['vendor_uid'] != null) {
      normalized['vendor_id'] = normalized['vendor_uid'];
    }
    if ((normalized['user_id']?.toString().trim() ?? '').isEmpty &&
        normalized['user_uid'] != null) {
      normalized['user_id'] = normalized['user_uid'];
    }
    if ((normalized['total']?.toString().trim() ?? '').isEmpty &&
        normalized['total_amount'] != null) {
      normalized['total'] = normalized['total_amount'];
    }

    return normalized;
  }

  Future<Map<String, dynamic>?> _findExistingInvoice({
    required String bookingId,
    required String userId,
  }) async {
    if (bookingId.isEmpty) {
      return null;
    }

    try {
      final existing = await supabase
          .from('invoices')
          .select()
          .eq('booking_id', bookingId)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return existing == null
          ? null
          : _normalizeRow(Map<String, dynamic>.from(existing));
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _findExistingPayment({
    required String bookingId,
    required String userId,
  }) async {
    if (bookingId.isEmpty) {
      return null;
    }

    try {
      final existing = await supabase
          .from('payments')
          .select()
          .eq('booking_id', bookingId)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return existing == null
          ? null
          : _normalizeRow(Map<String, dynamic>.from(existing));
    } catch (_) {
      return null;
    }
  }

  Future<void> _insertWithFallbacks({
    required String table,
    required List<Map<String, dynamic>> payloads,
    required String failureHint,
  }) async {
    Object? lastError;

    for (final payload in payloads) {
      final sanitized = Map<String, dynamic>.from(payload)
        ..removeWhere((key, value) => value == null);
      try {
        await supabase.from(table).insert(sanitized);
        return;
      } catch (error) {
        lastError = error;
      }
    }

    throw Exception('$failureHint\nDetails: $lastError');
  }

  Future<void> _updateWithFallbacks({
    required String table,
    required String matchColumn,
    required String matchValue,
    required List<Map<String, dynamic>> payloads,
    required String failureHint,
  }) async {
    Object? lastError;

    for (final payload in payloads) {
      final sanitized = Map<String, dynamic>.from(payload)
        ..removeWhere((key, value) => value == null);
      try {
        await supabase.from(table).update(sanitized).eq(matchColumn, matchValue);
        return;
      } catch (error) {
        lastError = error;
      }
    }

    throw Exception('$failureHint\nDetails: $lastError');
  }

  String? _firstNonEmpty(Object? first, [Object? second, Object? third]) {
    final values = [first, second, third];
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  String _capitalize(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return value;
    }
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }
}
