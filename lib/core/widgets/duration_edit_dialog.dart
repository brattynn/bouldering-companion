import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/duration_formatting.dart';

/// Hours/minutes editor used both to fix up a finished visit's saved
/// duration and to set a duration on a manually-logged past visit.
/// Returns the total minutes, or null if the user cancelled.
Future<int?> showDurationEditDialog(
  BuildContext context, {
  required int initialMinutes,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _DurationEditDialog(initialMinutes: initialMinutes),
  );
}

class _DurationEditDialog extends StatefulWidget {
  const _DurationEditDialog({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_DurationEditDialog> createState() => _DurationEditDialogState();
}

class _DurationEditDialogState extends State<_DurationEditDialog> {
  late final _hoursController = TextEditingController(
    text: '${widget.initialMinutes ~/ 60}',
  );
  late final _minutesController = TextEditingController(
    text: '${widget.initialMinutes % 60}',
  );

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  void _save() {
    final hours = int.tryParse(_hoursController.text) ?? 0;
    final minutes = int.tryParse(_minutesController.text) ?? 0;
    final total = (hours * 60 + minutes).clamp(0, maxVisitDurationMinutes);
    Navigator.of(context).pop(total);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Visit duration'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('duration_hours_field'),
                  controller: _hoursController,
                  decoration: const InputDecoration(labelText: 'Hours'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  key: const Key('duration_minutes_field'),
                  controller: _minutesController,
                  decoration: const InputDecoration(labelText: 'Minutes'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Max ${maxVisitDurationMinutes ~/ 60}h',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
