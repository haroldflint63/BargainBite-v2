import 'package:flutter/material.dart';

import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Form for a new class. [show] returns null when it is dismissed.
class AddClassSheet extends StatefulWidget {
  const AddClassSheet({super.key});

  static Future<ClassBlock?> show(BuildContext context) =>
      showModalBottomSheet<ClassBlock>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AddClassSheet(),
      );

  @override
  State<AddClassSheet> createState() => _AddClassSheetState();
}

class _AddClassSheetState extends State<AddClassSheet> {
  String _label = '';
  int _day = 0;
  int _startHour = 9;
  int _endHour = 10;
  CampusBuilding _building = CampusBuilding.jacarandaHall;
  String? _error;

  void _submit() {
    final label = _label.trim();
    if (label.isEmpty) {
      setState(() => _error = 'Enter a class name.');
      return;
    }
    if (_endHour <= _startHour) {
      setState(() => _error = 'The class must end after it starts.');
      return;
    }
    Navigator.pop(
      context,
      ClassBlock(
        id: 'u${DateTime.now().microsecondsSinceEpoch}',
        label: label,
        day: _day,
        startHour: _startHour,
        endHour: _endHour,
        location: _building,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Add a class', style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Class label (e.g. COMP 110)',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => _label = v,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _day,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: List.generate(
                      7,
                      (i) => DropdownMenuItem(
                          value: i, child: Text(WeekPlan.dayNames[i]))),
                  onChanged: (v) => setState(() => _day = v ?? 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _startHour,
                  decoration: const InputDecoration(labelText: 'Start'),
                  items: List.generate(
                      14,
                      (i) => DropdownMenuItem(
                          value: 7 + i, child: Text('${7 + i}:00'))),
                  onChanged: (v) => setState(() => _startHour = v ?? 9),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _endHour,
                  decoration: const InputDecoration(labelText: 'End'),
                  items: List.generate(
                      14,
                      (i) => DropdownMenuItem(
                          value: 8 + i, child: Text('${8 + i}:00'))),
                  onChanged: (v) => setState(() => _endHour = v ?? 10),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<CampusBuilding>(
              value: _building,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Building'),
              items: CampusBuilding.values
                  .map((b) => DropdownMenuItem(value: b, child: Text(b.label)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _building = v ?? CampusBuilding.jacarandaHall),
            ),
            const SizedBox(height: 16),
            if (_error case final error?) ...[
              Text(error, style: BBText.caption.copyWith(color: c.brand)),
              const SizedBox(height: 12),
            ],
            GradientButton(
              label: 'Add to week',
              icon: Icons.add_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
