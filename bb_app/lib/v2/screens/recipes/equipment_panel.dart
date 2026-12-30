import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/recipe.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Chooses what the student can cook with today. The profile stays as it is.
class EquipmentPanel extends StatefulWidget {
  const EquipmentPanel(this.selected, {super.key});

  final Set<Equipment> selected;

  /// The chosen tools, or null when the panel was closed without a choice.
  static Future<Set<Equipment>?> show(
          BuildContext context, Set<Equipment>? selected) =>
      showPanel(
          context, (_) => EquipmentPanel(selected ?? Equipment.values.toSet()));

  @override
  State<EquipmentPanel> createState() => _EquipmentPanelState();
}

class _EquipmentPanelState extends State<EquipmentPanel> {
  late Set<Equipment> _selected = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    Widget preset(String label, Set<Equipment> tools) => ActionChip(
          label: Text(label),
          onPressed: () => setState(() => _selected = {...tools}),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What can you use?', style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text('Recipes that need anything you leave out are hidden.',
                style: BBText.body.copyWith(color: c.muted)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              preset('My profile', context.read<BBAppState>().rules.equipment),
              preset('No appliances', const {}),
              preset('Full kitchen', Equipment.values.toSet()),
            ]),
            const SizedBox(height: 8),
            for (final tool in Equipment.values)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: c.brand,
                title:
                    Text(tool.label, style: BBText.body.copyWith(color: c.ink)),
                value: _selected.contains(tool),
                onChanged: (on) => setState(
                    () => on! ? _selected.add(tool) : _selected.remove(tool)),
              ),
            const SizedBox(height: 8),
            Text('Housing rules on appliances vary. Check yours first.',
                style: BBText.caption.copyWith(color: c.muted)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _selected),
                child: const Text('Show recipes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
