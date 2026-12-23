import 'dart:async';

import 'package:flutter/material.dart';

// Assignment deadlines and effort are entered in whole minutes.
class PriorityClock extends StatefulWidget {
  const PriorityClock({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<PriorityClock> createState() => _PriorityClockState();
}

class _PriorityClockState extends State<PriorityClock> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _scheduleNextMinute();
  }

  void _scheduleNextMinute() {
    _timer?.cancel();
    final now = DateTime.now();
    final nextMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _timer = Timer(nextMinute.difference(now), _refresh);
  }

  void _refresh() {
    setState(() {});
    _scheduleNextMinute();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
