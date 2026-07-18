import 'package:flutter/material.dart';

import 'count_stepper.dart';

class LogEntryEditResult {
  const LogEntryEditResult({
    required this.sends,
    required this.fails,
    required this.notes,
  });

  final int sends;
  final int fails;
  final String? notes;
}

/// Shared sends/fails/notes editor used by both the Route detail history
/// list and the Visit detail log list, since they edit the same underlying
/// VisitRouteLog entries.
Future<LogEntryEditResult?> showLogEntryEditDialog(
  BuildContext context, {
  required String routeName,
  required int initialSends,
  required int initialFails,
  required String? initialNotes,
}) {
  return showDialog<LogEntryEditResult>(
    context: context,
    builder: (context) => _LogEntryEditDialog(
      routeName: routeName,
      initialSends: initialSends,
      initialFails: initialFails,
      initialNotes: initialNotes,
    ),
  );
}

class _LogEntryEditDialog extends StatefulWidget {
  const _LogEntryEditDialog({
    required this.routeName,
    required this.initialSends,
    required this.initialFails,
    required this.initialNotes,
  });

  final String routeName;
  final int initialSends;
  final int initialFails;
  final String? initialNotes;

  @override
  State<_LogEntryEditDialog> createState() => _LogEntryEditDialogState();
}

class _LogEntryEditDialogState extends State<_LogEntryEditDialog> {
  late int _sends = widget.initialSends;
  late int _fails = widget.initialFails;
  late final _notesController = TextEditingController(
    text: widget.initialNotes ?? '',
  );

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.routeName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 16,
              runSpacing: 8,
              children: [
                CountStepper(
                  key: const Key('sends_stepper'),
                  label: 'Sends',
                  value: _sends,
                  color: scheme.tertiary,
                  onChanged: (v) => setState(() => _sends = v),
                ),
                CountStepper(
                  key: const Key('fails_stepper'),
                  label: 'Fails',
                  value: _fails,
                  color: scheme.error,
                  onChanged: (v) => setState(() => _fails = v),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes'),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            LogEntryEditResult(
              sends: _sends,
              fails: _fails,
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
            ),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
