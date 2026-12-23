import 'package:flutter/material.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatTimeRange(BuildContext context, DateTime start, DateTime end) {
  final from = TimeOfDay.fromDateTime(start).format(context);
  final midnight = DateTime(start.year, start.month, start.day + 1);
  final to = end == midnight
      ? '24:00'
      : TimeOfDay.fromDateTime(end).format(context);
  return '$from – $to';
}

String formatDueDate(DateTime dateTime, {bool includeTime = true}) {
  final date =
      '${_weekdays[dateTime.weekday - 1]}, ${dateTime.day} ${_months[dateTime.month - 1]}';
  if (!includeTime) return date;

  final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  final period = dateTime.hour < 12 ? 'AM' : 'PM';
  return '$date at $hour:$minute $period';
}
