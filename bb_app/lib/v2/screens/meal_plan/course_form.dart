import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Adds a course, or edits every meeting of one.
class CourseForm extends StatefulWidget {
  const CourseForm({super.key, this.meetings = const []});

  /// The meetings being edited. Empty when adding.
  final List<ClassBlock> meetings;

  static Future<void> show(BuildContext context, {ClassBlock? edit}) {
    final state = context.read<BBAppState>();
    final meetings = edit == null ? const <ClassBlock>[] : state.courseOf(edit);
    return showPanel(context, (_) => CourseForm(meetings: meetings));
  }

  /// Asks first, then removes the whole course. Undo brings it back.
  static Future<bool> confirmRemove(
      BuildContext context, ClassBlock block) async {
    final state = context.read<BBAppState>();
    final messenger = ScaffoldMessenger.of(context);
    final meetings = state.courseOf(block);
    final days = meetings.map((m) => WeekPlan.dayNames[m.day]).join(', ');
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${block.label}?'),
        content: Text('This removes its meetings on $days, and your meals are '
            'planned again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove != true) return false;
    state.removeCourse(block.courseId);
    _offerUndo(messenger, state, '${block.label} removed.');
    return true;
  }

  static void _offerUndo(
          ScaffoldMessengerState messenger, BBAppState state, String message) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(message),
          action: SnackBarAction(label: 'Undo', onPressed: state.undoClasses),
        ));

  @override
  State<CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<CourseForm> {
  late final ClassBlock? _old = widget.meetings.firstOrNull;
  late final _label = TextEditingController(text: _old?.label);
  late final _title = TextEditingController(text: _old?.title);
  late final _room = TextEditingController(text: _old?.room);
  late final _days = {for (final m in widget.meetings) m.day};
  late int _start = _old?.start ?? 9 * 60;
  late int _end = _old?.end ?? 10 * 60 + 15;
  late bool _online = _old?.online ?? false;
  late CampusBuilding _building =
      _old?.location ?? CampusBuilding.jacarandaHall;
  late DateTime? _firstDay = _old?.firstDay;
  late DateTime? _lastDay = _old?.lastDay;
  late int? _reminder = _old?.reminderMinutes;
  String? _error;

  /// The overlap the student has already been told about.
  String? _acceptedClash;

  @override
  void dispose() {
    _label.dispose();
    _title.dispose();
    _room.dispose();
    super.dispose();
  }

  String? _problem() {
    if (_label.text.trim().isEmpty) {
      return 'Enter the course number, such as COMP 110.';
    }
    if (_days.isEmpty) return 'Choose at least one day.';
    if (_end <= _start) return 'The class must end after it starts.';
    if (_firstDay != null &&
        _lastDay != null &&
        _lastDay!.isBefore(_firstDay!)) {
      return 'The last day must be after the first day.';
    }
    return null;
  }

  void _save() {
    final state = context.read<BBAppState>();
    final problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final clashes = [
      for (final day in _days.toList()..sort())
        if (state.clash(day, _start, _end, exceptCourse: _old?.courseId)
            case final other?)
          '${other.label} on ${WeekPlan.dayNames[day]}, ${other.timeLabel}',
    ].join('; ');
    if (clashes.isNotEmpty && clashes != _acceptedClash) {
      setState(() {
        _acceptedClash = clashes;
        _error = 'This overlaps $clashes. Change the time, or save it anyway.';
      });
      return;
    }
    final courseId =
        _old?.courseId ?? 'u${DateTime.now().microsecondsSinceEpoch}';
    final messenger = ScaffoldMessenger.of(context);
    final label = _label.text.trim();
    state.saveCourse([
      for (final day in _days)
        ClassBlock(
          id: '$courseId-$day',
          courseId: courseId,
          label: label,
          title: _title.text.trim(),
          day: day,
          start: _start,
          end: _end,
          location: _building,
          room: _online ? '' : _room.text.trim(),
          online: _online,
          firstDay: _firstDay,
          lastDay: _lastDay,
          reminderMinutes: _reminder,
        ),
    ]);
    Navigator.pop(context);
    CourseForm._offerUndo(messenger, state, '$label saved.');
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    if (await CourseForm.confirmRemove(context, _old!)) navigator.pop();
  }

  Future<void> _pickTime({required bool start}) async {
    final minute = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: start ? 'Class starts' : 'Class ends',
    );
    if (picked == null) return;
    setState(() {
      final value = picked.hour * 60 + picked.minute;
      if (start) {
        // Keep the length of the class.
        final length = _end - _start;
        _start = value;
        _end = (value + length).clamp(0, 24 * 60 - 1);
      } else {
        _end = value;
      }
    });
  }

  Future<void> _pickDate({required bool first}) async {
    final today = context.read<BBAppState>().now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (first ? _firstDay : _lastDay) ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2),
      helpText: first ? 'First day of class' : 'Last day of class',
    );
    if (picked == null) return;
    setState(() => first ? _firstDay = picked : _lastDay = picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    const gap = SizedBox(height: 14);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_old == null ? 'Add a class' : 'Edit ${_old.label}',
              style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 16),
          TextField(
            controller: _label,
            maxLength: 40,
            decoration: const InputDecoration(
                labelText: 'Course number',
                hintText: 'COMP 110',
                counterText: ''),
          ),
          gap,
          TextField(
            controller: _title,
            maxLength: 80,
            decoration: const InputDecoration(
                labelText: 'Course name (optional)', counterText: ''),
          ),
          gap,
          Text('Days', style: BBText.bodyStrong.copyWith(color: c.ink)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (i, name) in WeekPlan.dayNames.indexed)
              FilterChip(
                label: Text(name),
                selected: _days.contains(i),
                onSelected: (on) =>
                    setState(() => on ? _days.add(i) : _days.remove(i)),
              ),
          ]),
          gap,
          Row(children: [
            Expanded(
              child: _PickerField(
                label: 'Starts',
                value: formatMinute(_start),
                icon: Icons.schedule_rounded,
                onTap: () => _pickTime(start: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'Ends',
                value: formatMinute(_end),
                icon: Icons.schedule_rounded,
                onTap: () => _pickTime(start: false),
              ),
            ),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title:
                Text('Meets online', style: BBText.body.copyWith(color: c.ink)),
            value: _online,
            onChanged: (on) => setState(() => _online = on),
          ),
          if (!_online) ...[
            DropdownButtonFormField<CampusBuilding>(
              value: _building,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Building'),
              items: [
                for (final b in CampusBuilding.values)
                  DropdownMenuItem(value: b, child: Text(b.label)),
              ],
              onChanged: (b) => setState(() => _building = b!),
            ),
            gap,
            TextField(
              controller: _room,
              maxLength: 12,
              decoration: const InputDecoration(
                  labelText: 'Room (optional)', counterText: ''),
            ),
            gap,
          ],
          Row(children: [
            Expanded(
              child: _PickerField(
                label: 'First day (optional)',
                value: _dateLabel(_firstDay),
                icon: Icons.event_rounded,
                onTap: () => _pickDate(first: true),
                onClear: _firstDay == null
                    ? null
                    : () => setState(() => _firstDay = null),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'Last day (optional)',
                value: _dateLabel(_lastDay),
                icon: Icons.event_rounded,
                onTap: () => _pickDate(first: false),
                onClear: _lastDay == null
                    ? null
                    : () => setState(() => _lastDay = null),
              ),
            ),
          ]),
          gap,
          DropdownButtonFormField<int?>(
            value: _reminder,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Reminder',
              helperText:
                  'Works in your own calendar after you export the week.',
              helperMaxLines: 2,
            ),
            items: [
              for (final minutes in {null, 10, 15, 30, 60, _reminder})
                DropdownMenuItem(
                  value: minutes,
                  child: Text(minutes == null
                      ? 'No reminder'
                      : '$minutes minutes before'),
                ),
            ],
            onChanged: (minutes) => setState(() => _reminder = minutes),
          ),
          const SizedBox(height: 18),
          if (_error case final error?) ...[
            Semantics(
              liveRegion: true,
              child:
                  Text(error, style: BBText.bodyStrong.copyWith(color: c.link)),
            ),
            const SizedBox(height: 12),
          ],
          GradientButton(
            label: _acceptedClash == null ? 'Save class' : 'Save anyway',
            onPressed: _save,
          ),
          if (_old != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _remove,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              label: const Text('Remove this class'),
            ),
          ],
        ],
      ),
    );
  }

  static String _dateLabel(DateTime? day) =>
      day == null ? 'Not set' : '${day.month}/${day.day}/${day.year}';
}

/// A read-only field that opens a picker.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(BBTokens.r12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: onClear == null
                  ? Icon(icon, size: 18)
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
            child: Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BBText.body.copyWith(color: BBColors.of(context).ink)),
          ),
        ),
      );
}
