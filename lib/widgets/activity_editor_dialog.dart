import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';

/// A pop-up form used both to add a new activity and to edit one.
/// It returns the finished Activity, or nothing if cancelled.
class ActivityEditorDialog extends StatefulWidget {
  const ActivityEditorDialog({super.key, this.existing});

  /// If given, the form edits this activity instead of creating a new one.
  final Activity? existing;

  @override
  State<ActivityEditorDialog> createState() => _ActivityEditorDialogState();
}

class _ActivityEditorDialogState extends State<ActivityEditorDialog> {
  late final TextEditingController _title;
  late ActivityCategory _category;
  late int _start;
  late int _end;
  late final Set<int> _reminders;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _category = e?.category ?? ActivityCategory.general;
    _start = e?.startMinutes ?? 9 * 60;
    _end = e?.endMinutes ?? 10 * 60;
    // New activities start with "15 min before" and "At start".
    _reminders = {...(e?.reminders ?? const [15, 0])};
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    setState(() {
      final minutes = picked.hour * 60 + picked.minute;
      if (isStart) {
        _start = minutes;
      } else {
        _end = minutes;
      }
      _error = null;
    });
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Please enter a title.');
      return;
    }
    if (_end <= _start) {
      setState(() => _error = 'End time must be after the start time.');
      return;
    }
    final reminders = _reminders.toList()..sort();
    Navigator.of(context).pop(
      Activity(
        id: widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        category: _category,
        startMinutes: _start,
        endMinutes: _end,
        reminders: reminders,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: Text(widget.existing == null ? 'Add activity' : 'Edit activity'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _title,
              autofocus: widget.existing == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Category',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ActivityCategory.values)
                  ChoiceChip(
                    label: Text(c.label),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text('Starts at ${formatMinutes(_start)}'),
                onPressed: () => _pickTime(isStart: true),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text('Ends at ${formatMinutes(_end)}'),
                onPressed: () => _pickTime(isStart: false),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Reminders',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in reminderChoices)
                  FilterChip(
                    label: Text(reminderLabel(minutes)),
                    selected: _reminders.contains(minutes),
                    onSelected: (picked) => setState(() {
                      if (picked) {
                        _reminders.add(minutes);
                      } else {
                        _reminders.remove(minutes);
                      }
                    }),
                  ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
          ],
        ),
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