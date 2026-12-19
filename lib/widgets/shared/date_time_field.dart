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
    this.useTimeWheel = false,
    this.errorText,
    this.displayValue,
  });

  final String label;
  final DateTime? value;
  final DateTimePickerMode pickerMode;
  final ValueChanged<DateTime?> onChanged;
  final bool useTimeWheel;
  final String? errorText;
  final String? displayValue;

  Future<void> _pick(BuildContext context) async {
    var selected = value ?? DateTime.now();
    if (pickerMode != DateTimePickerMode.time) {
      final date = await showDatePicker(
        context: context,
        initialDate: selected,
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
      final time = useTimeWheel
          ? await _pickWheelTime(context, selected)
          : await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(selected),
            );
      if (!context.mounted || time == null) return;
      selected = DateTime(
        selected.year,
        selected.month,
        selected.day,
        time.hour,
        time.minute,
      );
    }
    onChanged(selected);
  }

  Future<TimeOfDay?> _pickWheelTime(BuildContext context, DateTime initial) {
    var draft = TimeOfDay.fromDateTime(initial);
    return showModalBottomSheet<TimeOfDay>(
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
                      onDateTimeChanged: (time) =>
                          draft = TimeOfDay.fromDateTime(time),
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

  @override
  Widget build(BuildContext context) {
    final formattedText = value == null
        ? ''
        : switch (pickerMode) {
            DateTimePickerMode.date => MaterialLocalizations.of(
              context,
            ).formatMediumDate(value!),
            DateTimePickerMode.time => TimeOfDay.fromDateTime(
              value!,
            ).format(context),
            DateTimePickerMode.dateTime =>
              '${MaterialLocalizations.of(context).formatMediumDate(value!)} ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(value!))}',
          };
    final text = displayValue ?? formattedText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(8),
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
