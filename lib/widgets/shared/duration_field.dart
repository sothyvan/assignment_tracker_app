import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

class DurationField extends StatelessWidget {
  const DurationField({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowClear = true,
    this.errorText,
  });

  final Duration? value;
  final ValueChanged<Duration?> onChanged;
  final bool allowClear;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final selected = await showModalBottomSheet<Duration>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _DurationWheel(initial: value ?? Duration.zero),
    );
    if (context.mounted && selected != null) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final duration = value;
    final text = duration == null
        ? 'Select estimated effort'
        : '${duration.inHours} hr ${duration.inMinutes.remainder(60)} min';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.schedule_outlined, size: 20),
          suffixIcon: allowClear && duration != null
              ? IconButton(
                  tooltip: 'Clear estimated effort',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.close),
                )
              : const Icon(Icons.arrow_drop_down),
          errorText: errorText,
        ),
        child: Text(text),
      ),
    );
  }
}

class _DurationWheel extends StatefulWidget {
  const _DurationWheel({required this.initial});

  final Duration initial;

  @override
  State<_DurationWheel> createState() => _DurationWheelState();
}

class _DurationWheelState extends State<_DurationWheel> {
  late int _hours;
  late int _minutes;
  late final FixedExtentScrollController _hoursController;
  late final FixedExtentScrollController _minutesController;

  @override
  void initState() {
    super.initState();
    _hours = widget.initial.inHours;
    _minutes = widget.initial.inMinutes.remainder(60);
    _hoursController = FixedExtentScrollController(initialItem: _hours);
    _minutesController = FixedExtentScrollController(initialItem: _minutes);
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scroll = ScrollConfiguration.of(context);
    final textStyle = Theme.of(context).textTheme.titleMedium;
    final wheelTextStyle = textStyle?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w500,
    );
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 280,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  Expanded(
                    child: Text(
                      'Estimated effort',
                      textAlign: TextAlign.center,
                      style: textStyle,
                    ),
                  ),
                  TextButton(
                    onPressed: _hours == 0 && _minutes == 0
                        ? null
                        : () => Navigator.pop(
                            context,
                            Duration(hours: _hours, minutes: _minutes),
                          ),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Hours',
                    textAlign: TextAlign.center,
                    style: textStyle,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Minutes',
                    textAlign: TextAlign.center,
                    style: textStyle,
                  ),
                ),
              ],
            ),
            Expanded(
              child: ScrollConfiguration(
                behavior: scroll.copyWith(
                  dragDevices: {...scroll.dragDevices, PointerDeviceKind.mouse},
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: CupertinoPicker.builder(
                        scrollController: _hoursController,
                        itemExtent: MediaQuery.textScalerOf(context)
                            .scale(28)
                            .clamp(40, 80),
                        onSelectedItemChanged: (hours) =>
                            setState(() => _hours = hours),
                        itemBuilder: (_, index) => index < 0
                            ? null
                            : Center(
                                child: Text('$index', style: wheelTextStyle),
                              ),
                      ),
                    ),
                    Expanded(
                      child: CupertinoPicker.builder(
                        scrollController: _minutesController,
                        itemExtent: MediaQuery.textScalerOf(context)
                            .scale(28)
                            .clamp(40, 80),
                        childCount: 60,
                        onSelectedItemChanged: (minutes) =>
                            setState(() => _minutes = minutes),
                        itemBuilder: (_, index) => Center(
                          child: Text(
                            index.toString().padLeft(2, '0'),
                            style: wheelTextStyle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
