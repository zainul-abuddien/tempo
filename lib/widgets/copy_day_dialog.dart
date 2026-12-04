import 'package:material_ui/material_ui.dart';

const _fullDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// What the person chose in the copy form.
class CopyDayChoice {
  const CopyDayChoice(this.days, this.replace);

  final List<int> days;
  final bool replace;
}

/// A pop-up that asks which weekdays to copy to.
class CopyDayDialog extends StatefulWidget {
  const CopyDayDialog({super.key, required this.fromWeekday});

  final int fromWeekday;

  @override
  State<CopyDayDialog> createState() => _CopyDayDialogState();
}

class _CopyDayDialogState extends State<CopyDayDialog> {
  final Set<int> _selected = {};
  bool _replace = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Copy ${_fullDays[widget.fromWeekday - 1]} to...'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var day = 1; day <= 7; day++)
              if (day != widget.fromWeekday)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_fullDays[day - 1]),
                  value: _selected.contains(day),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _selected.add(day);
                    } else {
                      _selected.remove(day);
                    }
                  }),
                ),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Replace existing activities'),
              subtitle: Text(
                _replace
                    ? 'The chosen days will be cleared first.'
                    : 'Copies are added next to what is already there.',
              ),
              value: _replace,
              onChanged: (value) => setState(() => _replace = value),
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
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                    CopyDayChoice(_selected.toList()..sort(), _replace),
                  ),
          child: const Text('Copy'),
        ),
      ],
    );
  }
}