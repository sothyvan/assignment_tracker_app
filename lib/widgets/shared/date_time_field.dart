import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

enum DateTimePickerMode { date, time, dateTime }

class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.pickerMode,
    required this.onChanged,
    this.errorText,
    this.displayValue,
    this.endOfDay,
  });

  final String label;
  final DateTime? value;
  final DateTimePickerMode pickerMode;
  final ValueChanged<DateTime?> onChanged;
  final String? errorText;
  final String? displayValue;
  // End fields can also select midnight at the start of the next day.
  final DateTime? endOfDay;

  Future<void> _pick(BuildContext context) async {
    var selected = value ?? DateTime.now();
    if (pickerMode != DateTimePickerMode.time) {
      final date = await showDatePicker(
        context: context,
        initialDate: selected,
        builder: (context, child) {
          // Reserve room for the year beside the calendar's month arrows.
          final theme = DatePickerTheme.of(context);
          final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
          if (MediaQuery.sizeOf(context).width >= 360 || scale <= 1) {
            return child!;
          }
          return DatePickerTheme(
            data: theme.copyWith(
              toggleButtonTextStyle: theme.toggleButtonTextStyle?.copyWith(
                fontSize: (13 / scale).clamp(9, 13),
              ),
            ),
            child: child!,
          );
        },
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (!context.mounted) return;
      if (date == null) return;
      selected = DateTime(
        date.year,
        date.month,
        date.day,
        selected.hour,
        selected.minute,
      );
    }
    if (pickerMode != DateTimePickerMode.date) {
      final time = await _pickWheelTime(context, selected);
      if (!context.mounted || time == null) return;
      selected = time;
    }
    onChanged(selected);
  }

  Future<DateTime?> _pickWheelTime(BuildContext context, DateTime initial) {
    final midnight = endOfDay;
    final day = midnight == null
        ? initial
        : DateTime(midnight.year, midnight.month, midnight.day - 1);
    DateTime onDay(DateTime time) =>
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    var draft = initial == midnight ? initial : onDay(initial);
    return showModalBottomSheet<DateTime>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final scroll = ScrollConfiguration.of(sheetContext);
        return SafeArea(
          top: false,
          child: SizedBox(
            height: 280,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('Cancel'),
                      ),
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext, draft),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                if (midnight != null)
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext, midnight),
                    child: const Text('End of day (24:00)'),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: ScrollConfiguration(
                    behavior: scroll.copyWith(
                      dragDevices: {
                        ...scroll.dragDevices,
                        PointerDeviceKind.mouse,
                      },
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      initialDateTime: initial,
                      use24hFormat: MediaQuery.alwaysUse24HourFormatOf(
                        sheetContext,
                      ),
                      onDateTimeChanged: (time) => draft = onDay(time),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _displayText(BuildContext context) {
    final selected = value;
    if (selected == null) return '';
    if (selected == endOfDay) return '24:00';
    final time = TimeOfDay.fromDateTime(selected).format(context);
    if (pickerMode == DateTimePickerMode.time) return time;
    final date = MaterialLocalizations.of(context).formatMediumDate(selected);
    if (pickerMode == DateTimePickerMode.date) return date;
    return '$date $time';
  }

  @override
  Widget build(BuildContext context) {
    final text = displayValue ?? _displayText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _pick(context),
          child: InputDecorator(
            decoration: InputDecoration(
              suffixIcon: Icon(
                pickerMode == DateTimePickerMode.time
                    ? Icons.schedule_outlined
                    : Icons.calendar_today_outlined,
              ),
              errorText: errorText,
            ),
            child: Text(text.isEmpty ? 'Select $label' : text),
          ),
        ),
      ],
    );
  }
}
