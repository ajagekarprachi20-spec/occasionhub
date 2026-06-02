import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentUtils {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Rs. ',
    decimalDigits: 0,
  );

  static String formatCurrency(num? value) {
    return _currencyFormatter.format(value ?? 0);
  }

  static String formatDate(dynamic rawValue) {
    final parsed = DateTime.tryParse((rawValue ?? '').toString());
    if (parsed == null) {
      return (rawValue ?? '-').toString();
    }
    return DateFormat('dd MMM yyyy').format(parsed.toLocal());
  }

  static String formatDateTime(dynamic rawValue) {
    final parsed = DateTime.tryParse((rawValue ?? '').toString());
    if (parsed == null) {
      return (rawValue ?? '-').toString();
    }
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed.toLocal());
  }

  static num totalFor(Map<String, dynamic> payment) {
    return _numValue(
      payment['total'] ??
          payment['total_amount'] ??
          payment['price'] ??
          payment['package_price'],
    );
  }

  static num advanceFor(Map<String, dynamic> payment) {
    final explicit = _numValue(payment['advance_paid']);
    if (explicit > 0) {
      return explicit;
    }
    return percentAmount(totalFor(payment), advancePercentForBooking(payment));
  }

  static num recordedAdvanceFor(Map<String, dynamic> payment) {
    return _numValue(payment['advance_paid']);
  }

  static num advanceDueForBooking(Map<String, dynamic> booking) {
    final explicit = _numValue(booking['advance_due']);
    if (explicit > 0) {
      return explicit;
    }
    return percentAmount(
      bookingTotalFor(booking),
      advancePercentForBooking(booking),
    );
  }

  static num refundFor(Map<String, dynamic> payment) {
    return _numValue(payment['refund_amount']);
  }

  static num balanceFor(Map<String, dynamic> payment) {
    final explicit = _numValue(payment['balance_due']);
    if (explicit > 0) {
      return explicit;
    }
    final balance = totalFor(payment) - advanceFor(payment) - refundFor(payment);
    return balance < 0 ? 0 : balance;
  }

  static num bookingTotalFor(Map<String, dynamic> booking) {
    final direct = totalFor(booking);
    final guests = _numValue(booking['guest_count']);
    final pricePerGuest = _numValue(booking['price_per_guest']);
    if (direct > 0) {
      return direct;
    }
    if (guests > 0 && pricePerGuest > 0) {
      return guests * pricePerGuest;
    }
    return 0;
  }

  static double advancePercentForBooking(Map<String, dynamic> booking) {
    final value = _numValue(booking['advance_percent']);
    return value > 0 ? value.toDouble() : 25;
  }

  static double refundPercentForBooking(Map<String, dynamic> booking) {
    final value = _numValue(booking['refund_percent']);
    return value > 0 ? value.toDouble() : 0;
  }

  static num refundForBooking(Map<String, dynamic> booking) {
    final explicit = _numValue(booking['refund_amount']);
    if (explicit > 0) {
      return explicit;
    }
    return percentAmount(bookingTotalFor(booking), refundPercentForBooking(booking));
  }

  static num percentAmount(num total, double percent) {
    return (total * percent / 100).round();
  }

  static num _numValue(dynamic value) {
    if (value is num) {
      return value;
    }
    return num.tryParse((value ?? '').toString()) ?? 0;
  }

  static Future<bool> openPdfOrPrintableBill(Map<String, dynamic> invoice) async {
    final uri = _invoiceUri(invoice);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Uri _invoiceUri(Map<String, dynamic> invoice) {
    final rawUrl = invoice['pdf_url']?.toString().trim();
    final pdfUri = rawUrl == null || rawUrl.isEmpty ? null : Uri.tryParse(rawUrl);
    if (pdfUri != null) {
      return pdfUri;
    }

    final total = totalFor(invoice);
    final advance = advanceFor(invoice);
    final refund = refundFor(invoice);
    final balance = balanceFor(invoice);
    final refundPercent = _safeText(
      refundPercentForBooking(invoice).toStringAsFixed(0),
    );
    final customerName = _safeText(
      invoice['customer_name']?.toString() ?? 'Customer',
    );
    final vendorName = _safeText(
      invoice['vendor_name']?.toString() ?? 'OccasionHub Vendor',
    );
    final eventName = _safeText(
      invoice['event_name']?.toString() ?? 'Booked Event',
    );
    final invoiceId = _safeText(
      (invoice['invoice_id'] ?? invoice['id'] ?? '-').toString(),
    );
    final paymentId = _safeText((invoice['payment_id'] ?? '-').toString());
    final status = _safeText(
      (invoice['payment_status'] ?? 'completed').toString(),
    );
    final createdAt = _safeText(formatDateTime(invoice['created_at']));
    final refundUntil = _safeText(formatDate(invoice['refund_until']));

    final html = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>OccasionHub Bill $invoiceId</title>
  <style>
    :root {
      color-scheme: light;
      --brand: #0E5F5C;
      --accent: #F37B04;
      --ink: #173230;
      --muted: #5C6D6B;
      --line: #D8E7E6;
      --paper: #F4FBFA;
      --white: #FFFFFF;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: Arial, Helvetica, sans-serif;
      background: linear-gradient(180deg, #EAF7F5 0%, #FDFEFE 100%);
      color: var(--ink);
      padding: 24px;
    }
    .sheet {
      max-width: 860px;
      margin: 0 auto;
      background: var(--white);
      border-radius: 24px;
      border: 1px solid var(--line);
      box-shadow: 0 22px 45px rgba(14, 95, 92, 0.12);
      overflow: hidden;
    }
    .hero {
      padding: 28px 32px;
      background: linear-gradient(135deg, var(--brand), #184A56 65%, var(--accent));
      color: white;
    }
    .hero h1 {
      margin: 0 0 8px;
      font-size: 30px;
    }
    .hero p {
      margin: 0;
      opacity: 0.9;
    }
    .content {
      padding: 28px 32px 32px;
    }
    .topbar {
      display: flex;
      justify-content: space-between;
      gap: 16px;
      align-items: center;
      flex-wrap: wrap;
      margin-bottom: 24px;
    }
    .badge {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      border-radius: 999px;
      padding: 10px 16px;
      font-weight: 700;
      color: var(--brand);
      background: var(--paper);
      border: 1px solid rgba(14, 95, 92, 0.12);
    }
    .print-button {
      border: none;
      border-radius: 999px;
      padding: 12px 18px;
      background: var(--brand);
      color: white;
      font-weight: 700;
      cursor: pointer;
    }
    .grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
      gap: 16px;
      margin-bottom: 24px;
    }
    .card {
      border: 1px solid var(--line);
      border-radius: 18px;
      padding: 16px;
      background: #FBFEFD;
    }
    .label {
      font-size: 12px;
      letter-spacing: 0.08em;
      text-transform: uppercase;
      color: var(--muted);
      margin-bottom: 8px;
    }
    .value {
      font-size: 18px;
      font-weight: 700;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      margin-top: 8px;
    }
    td {
      padding: 14px 0;
      border-bottom: 1px solid var(--line);
    }
    td:last-child {
      text-align: right;
      font-weight: 700;
    }
    .total-row td {
      font-size: 18px;
      color: var(--brand);
      border-bottom: none;
      padding-top: 18px;
    }
    .footnote {
      margin-top: 24px;
      color: var(--muted);
      font-size: 13px;
      line-height: 1.5;
    }
    @media print {
      body {
        background: white;
        padding: 0;
      }
      .sheet {
        box-shadow: none;
        border: none;
        border-radius: 0;
      }
      .print-button {
        display: none;
      }
    }
  </style>
</head>
<body>
  <div class="sheet">
    <div class="hero">
      <h1>OccasionHub Event Bill</h1>
      <p>Printable invoice for completed events, advance payments and refunds.</p>
    </div>
    <div class="content">
      <div class="topbar">
        <div class="badge">Invoice ID: $invoiceId</div>
        <button class="print-button" onclick="window.print()">Print / Save PDF</button>
      </div>
      <div class="grid">
        <div class="card">
          <div class="label">Customer</div>
          <div class="value">$customerName</div>
        </div>
        <div class="card">
          <div class="label">Vendor</div>
          <div class="value">$vendorName</div>
        </div>
        <div class="card">
          <div class="label">Event</div>
          <div class="value">$eventName</div>
        </div>
        <div class="card">
          <div class="label">Payment Status</div>
          <div class="value">$status</div>
        </div>
        <div class="card">
          <div class="label">Payment ID</div>
          <div class="value">$paymentId</div>
        </div>
        <div class="card">
          <div class="label">Generated At</div>
          <div class="value">$createdAt</div>
        </div>
        <div class="card">
          <div class="label">Refund Until</div>
          <div class="value">$refundUntil</div>
        </div>
      </div>

      <table>
        <tr>
          <td>Total Event Amount</td>
          <td>${formatCurrency(total)}</td>
        </tr>
        <tr>
          <td>Amount Paid</td>
          <td>${formatCurrency(advance)}</td>
        </tr>
        <tr>
          <td>Refund Amount ($refundPercent%)</td>
          <td>${formatCurrency(refund)}</td>
        </tr>
        <tr class="total-row">
          <td>Balance Due</td>
          <td>${formatCurrency(balance)}</td>
        </tr>
      </table>

      <div class="footnote">
        Use the print action to save this bill as a PDF from your device if a hosted PDF file is not attached yet.
      </div>
    </div>
  </div>
</body>
</html>
''';

    return Uri.dataFromString(
      html,
      mimeType: 'text/html',
      encoding: utf8,
    );
  }

  static String _safeText(String value) {
    return const HtmlEscape(HtmlEscapeMode.element).convert(value);
  }
}
