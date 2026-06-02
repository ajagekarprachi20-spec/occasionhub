import 'package:flutter/material.dart';

Future<DateTime?> showBookingDatePickerDialog({
  required BuildContext context,
  required String title,
  required DateTime firstDate,
  required DateTime lastDate,
  required Set<DateTime> unavailableDates,
  DateTime? initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => BookingDatePickerDialog(
      title: title,
      firstDate: _dateOnly(firstDate),
      lastDate: _dateOnly(lastDate),
      unavailableDates: unavailableDates.map(_dateOnly).toSet(),
      initialDate: initialDate == null ? null : _dateOnly(initialDate),
    ),
  );
}

class BookingDatePickerDialog extends StatefulWidget {
  const BookingDatePickerDialog({
    super.key,
    required this.title,
    required this.firstDate,
    required this.lastDate,
    required this.unavailableDates,
    this.initialDate,
  });

  final String title;
  final DateTime firstDate;
  final DateTime lastDate;
  final Set<DateTime> unavailableDates;
  final DateTime? initialDate;

  @override
  State<BookingDatePickerDialog> createState() =>
      _BookingDatePickerDialogState();
}

class _BookingDatePickerDialogState extends State<BookingDatePickerDialog> {
  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    final seed = widget.initialDate ?? widget.firstDate;
    _visibleMonth = DateTime(seed.year, seed.month);
  }

  bool get _canGoPrevious {
    final previousMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
    return !previousMonth.isBefore(
      DateTime(widget.firstDate.year, widget.firstDate.month),
    );
  }

  bool get _canGoNext {
    final nextMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
    return !nextMonth.isAfter(
      DateTime(widget.lastDate.year, widget.lastDate.month),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = _buildCalendarCells();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: _canGoPrevious
                      ? () {
                          setState(() {
                            _visibleMonth = DateTime(
                              _visibleMonth.year,
                              _visibleMonth.month - 1,
                            );
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _monthLabel(_visibleMonth),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _canGoNext
                      ? () {
                          setState(() {
                            _visibleMonth = DateTime(
                              _visibleMonth.year,
                              _visibleMonth.month + 1,
                            );
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: _weekdays
                  .map(
                    (weekday) => Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            weekday,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 4),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: days.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final date = days[index];
                if (date == null) {
                  return const SizedBox.shrink();
                }

                final dateOnly = _dateOnly(date);
                final isUnavailable =
                    widget.unavailableDates.contains(dateOnly);
                final isSelected = _selectedDate == dateOnly;
                final isToday = _dateOnly(DateTime.now()) == dateOnly;
                final isOutOfRange = dateOnly.isBefore(widget.firstDate) ||
                    dateOnly.isAfter(widget.lastDate);
                final isEnabled = !isUnavailable && !isOutOfRange;

                final Color textColor;
                if (isSelected) {
                  textColor = Colors.white;
                } else if (isUnavailable) {
                  textColor = Colors.red.shade700;
                } else if (isOutOfRange) {
                  textColor = Colors.grey.shade400;
                } else {
                  textColor = theme.colorScheme.onSurface;
                }

                BoxDecoration? decoration;
                if (isSelected) {
                  decoration = BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  );
                } else if (isUnavailable) {
                  decoration = BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.red.shade300),
                  );
                } else if (isToday) {
                  decoration = BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.colorScheme.primary),
                  );
                }

                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: !isEnabled
                      ? null
                      : () {
                          setState(() => _selectedDate = dateOnly);
                        },
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: decoration,
                          alignment: Alignment.center,
                          child: Text(
                            '${date.day}',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isUnavailable)
                          Container(
                            width: 26,
                            height: 2,
                            color: Colors.red.shade400,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: const [
                _LegendChip(
                  label: 'Available',
                  fillColor: Colors.white,
                  borderColor: Color(0xFFBDBDBD),
                ),
                _LegendChip(
                  label: 'Selected',
                  fillColor: Color(0xFF00695C),
                  borderColor: Color(0xFF00695C),
                  textColor: Colors.white,
                ),
                _LegendChip(
                  label: 'Unavailable',
                  fillColor: Color(0xFFFFEBEE),
                  borderColor: Color(0xFFE57373),
                  strikeThrough: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.unavailableDates.length} approved date(s) are unavailable for this vendor.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedDate == null
                        ? null
                        : () => Navigator.pop(context, _selectedDate),
                    child: const Text('Select'),
                  ),
                ),
              ],
            ),
            ],
          ),
        ),
      ),
    );
  }

  List<DateTime?> _buildCalendarCells() {
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final leadingEmptyCells = firstOfMonth.weekday - 1;
    final cells = List<DateTime?>.filled(
      leadingEmptyCells,
      null,
      growable: true,
    );

    for (var day = 1; day <= daysInMonth; day++) {
      cells.add(DateTime(_visibleMonth.year, _visibleMonth.month, day));
    }

    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return cells;
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.label,
    required this.fillColor,
    required this.borderColor,
    this.textColor,
    this.strikeThrough = false,
  });

  final String label;
  final Color fillColor;
  final Color borderColor;
  final Color? textColor;
  final bool strikeThrough;

  @override
  Widget build(BuildContext context) {
    final foreground = textColor ?? Colors.black87;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: fillColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
              ),
            ),
            if (strikeThrough)
              Container(
                width: 12,
                height: 2,
                color: borderColor,
              ),
          ],
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

DateTime _dateOnly(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}
