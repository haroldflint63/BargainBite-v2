import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../planner/week_planner.dart';
import '../../services/schedule_import_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Reads classes from a photo, then lets the student choose which to add.
class ImportScheduleSheet extends StatefulWidget {
  const ImportScheduleSheet({super.key, this.service, this.pickImage});

  final ScheduleImportService? service;
  final Future<XFile?> Function()? pickImage;

  /// Returns the classes to add, or null if the student closed the sheet.
  static Future<List<ClassBlock>?> show(BuildContext context) {
    final c = BBColors.of(context);
    return showModalBottomSheet<List<ClassBlock>>(
      context: context,
      backgroundColor: c.surface,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const ImportScheduleSheet(),
    );
  }

  @override
  State<ImportScheduleSheet> createState() => _ImportScheduleSheetState();
}

class _ImportScheduleSheetState extends State<ImportScheduleSheet> {
  late final _service = widget.service ?? ScheduleImportService();
  bool _reading = false;
  String? _error;
  List<ImportedClass> _found = const [];
  final _chosen = <String>{};

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<XFile?> _pickFromGallery() => ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600);

  Future<void> _pick() async {
    final file = await (widget.pickImage ?? _pickFromGallery)();
    if (file == null || !mounted) return;
    setState(() {
      _reading = true;
      _error = null;
    });
    final bytes = await file.readAsBytes();
    if (bytes.length > ScheduleImportService.maxBytes) {
      _finish(error: 'That image is too large. Try a screenshot instead.');
      return;
    }
    final found = await _service.read(bytes);
    _finish(
      found: found ?? const [],
      error: switch (found) {
        null => 'The photo could not be read right now. Please try again.',
        [] => 'No classes found. Try a clearer photo of your schedule.',
        _ => null,
      },
    );
  }

  void _finish({List<ImportedClass> found = const [], String? error}) {
    if (!mounted) return;
    setState(() {
      _reading = false;
      _error = error;
      _found = found;
      _chosen
        ..clear()
        ..addAll([
          for (final item in found)
            if (_clash(item.block) == null) item.block.id,
        ]);
    });
  }

  ClassBlock? _clash(ClassBlock block) => context
      .read<BBAppState>()
      .classDuring(block.day, block.startHour, block.endHour);

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Import from a photo',
                style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 6),
            Text(
              _found.isEmpty
                  ? 'Choose a screenshot or photo of your class schedule. It is '
                      'sent to Groq to be read, and BargainByte does not keep '
                      'it.'
                  : 'Check these before adding them. Times are rounded to '
                      'whole hours.',
              style: BBText.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 16),
            if (_error case final error?) ...[
              Text(error, style: BBText.bodyStrong.copyWith(color: c.brand)),
              const SizedBox(height: 12),
            ],
            for (final item in _found) _row(c, item),
            if (_reading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_found.isEmpty)
              GradientButton(
                label: 'Choose a photo',
                icon: Icons.photo_library_rounded,
                onPressed: _pick,
              )
            else ...[
              const SizedBox(height: 12),
              GradientButton(
                label: _chosen.length == 1
                    ? 'Add 1 class'
                    : 'Add ${_chosen.length} classes',
                icon: Icons.add_rounded,
                onPressed: _chosen.isEmpty
                    ? null
                    : () => Navigator.pop(context, [
                          for (final item in _found)
                            if (_chosen.contains(item.block.id)) item.block,
                        ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BBColors c, ImportedClass item) {
    final block = item.block;
    final clash = _clash(block);
    final note = clash != null
        ? 'Overlaps ${clash.label}'
        : item.buildingKnown
            ? block.location.label
            : 'Building not recognized, using ${block.location.label}';
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      activeColor: c.brand,
      value: _chosen.contains(block.id),
      onChanged: clash != null
          ? null
          : (on) => setState(
              () => on! ? _chosen.add(block.id) : _chosen.remove(block.id)),
      title: Text(
        '${block.label} · ${WeekPlan.dayNames[block.day]} '
        '${block.startHour}:00–${block.endHour}:00',
        style: BBText.bodyStrong.copyWith(color: c.ink),
      ),
      subtitle: Text(note, style: BBText.caption.copyWith(color: c.muted)),
    );
  }
}
