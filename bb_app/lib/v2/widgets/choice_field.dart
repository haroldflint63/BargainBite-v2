import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../theme/bb_theme.dart';

/// Larger text can need two lines, which a menu of fixed height would cut off.
bool _isLarge(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1;

/// A form field that opens a list of [options].
class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.helper,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final large = _isLarge(context);
    final field = DropdownButtonFormField<T>(
      value: value,
      isExpanded: true,
      isDense: !large,
      itemHeight: large ? null : kMinInteractiveDimension,
      style: BBText.body.copyWith(color: BBColors.of(context).ink),
      decoration: InputDecoration(labelText: label),
      items: [
        for (final MapEntry(:key, :value) in options.entries)
          DropdownMenuItem(value: key, child: Text(value)),
      ],
      onChanged: (chosen) => onChanged(chosen as T),
    );
    final about = helper;
    if (about == null) return field;
    // A helper text of the field itself would become a part of its button.
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      field,
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Text(about,
            style: BBText.caption.copyWith(color: BBColors.of(context).muted)),
      ),
    ]);
  }
}

/// Every building a student can choose, with its name.
final buildingNames = {for (final b in CampusBuilding.values) b: b.label};

/// Chooses where walking times start. [label] is read out before the building,
/// so exclude the same words on the screen from the semantics.
class BuildingPicker extends StatelessWidget {
  const BuildingPicker({super.key, required this.label, this.onChanged});

  final String label;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final home = context.select<BBAppState, CampusBuilding>((s) => s.home);
    return Semantics(
      container: true,
      label: label,
      child: DropdownButton<CampusBuilding>(
        value: home,
        isExpanded: true,
        itemHeight: _isLarge(context) ? null : kMinInteractiveDimension,
        style: BBText.bodyStrong.copyWith(color: BBColors.of(context).link),
        items: [
          for (final MapEntry(:key, :value) in buildingNames.entries)
            DropdownMenuItem(value: key, child: Text(value)),
        ],
        onChanged: (building) {
          onChanged?.call();
          context.read<BBAppState>().setHome(building!);
        },
      ),
    );
  }
}
