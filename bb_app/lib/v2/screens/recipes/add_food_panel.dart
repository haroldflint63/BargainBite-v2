import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/food_names.dart';
import '../../data/student_data.dart';
import '../../services/pantry_service.dart';
import '../../services/schedule_import_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Adds food to the pantry from a photo or a barcode. Nothing is saved until
/// the student has checked the list.
class AddFoodPanel extends StatefulWidget {
  const AddFoodPanel({super.key, this.service, this.pickImage});

  final PantryService? service;
  final Future<XFile?> Function()? pickImage;

  static Future<void> show(BuildContext context) =>
      showPanel(context, (_) => const AddFoodPanel());

  @override
  State<AddFoodPanel> createState() => _AddFoodPanelState();
}

class _AddFoodPanelState extends State<AddFoodPanel> {
  late final _service = widget.service ?? PantryService();
  final _barcode = TextEditingController();
  final _found = <PantryItem>[];
  final _chosen = <PantryItem>{};
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _service.dispose();
    _barcode.dispose();
    super.dispose();
  }

  void _show(Iterable<String> names, String source) {
    for (final name in names) {
      final food = foodNamed(name);
      final label = food?.label ?? name;
      if (_found.any((f) => f.name == label)) continue;
      final item = PantryItem(name: label, foodId: food?.id, source: source);
      _found.add(item);
      _chosen.add(item);
    }
  }

  Future<void> _run(Future<String?> Function() work) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final message = await work();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  // Resizing redraws the picture, which also drops its location and camera
  // details before it is sent.
  Future<XFile?> _choose() => ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600);

  Future<void> _photo() async {
    final file = await (widget.pickImage ?? _choose)();
    if (file == null || !mounted) return;
    await _run(() async {
      final bytes = await file.readAsBytes();
      if (bytes.length > ScheduleImportService.maxBytes) {
        return 'That photo is too large. Try a smaller one.';
      }
      final names = await _service.readPhoto(bytes);
      if (names == null) return 'The photo could not be read. Try again.';
      if (names.isEmpty) return 'No food was found in that photo.';
      _show(names, 'photo');
      return null;
    });
  }

  Future<void> _lookUp() async {
    final code = _barcode.text.trim();
    if (!PantryService.isBarcode(code)) {
      setState(() =>
          _message = 'Check the number. A barcode has 8, 12, 13 or 14 digits.');
      return;
    }
    await _run(() async {
      try {
        final name = await _service.lookUp(code);
        if (name == null) {
          return 'Open Food Facts does not list that product. Add it by name.';
        }
        _show([name], 'barcode');
        _barcode.clear();
        return null;
      } on Exception {
        return 'Open Food Facts did not answer. Add the food by name.';
      }
    });
  }

  void _save() {
    final messenger = ScaffoldMessenger.of(context);
    context.read<BBAppState>().addPantryItems(_chosen);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
        content: Text(_chosen.length == 1
            ? '1 item added to your pantry.'
            : '${_chosen.length} items added to your pantry.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add food', style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text(
            'Use a photo of your groceries or a receipt. It is sent to Groq to '
            'be read, and BargainByte does not keep it.',
            style: BBText.body.copyWith(color: c.muted),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _photo,
            icon: const Icon(Icons.photo_camera_outlined, size: 20),
            label: const Text('Choose a photo'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _barcode,
            keyboardType: TextInputType.number,
            maxLength: 14,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (_) => _lookUp(),
            decoration: InputDecoration(
              labelText: 'Barcode number',
              helperText: 'Looked up on Open Food Facts',
              counterText: '',
              suffixIcon: IconButton(
                tooltip: 'Look up',
                onPressed: _busy ? null : _lookUp,
                icon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(semanticsLabel: 'Reading'),
            ),
          if (_message case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child:
                    Text(message, style: BBText.body.copyWith(color: c.link)),
              ),
            ),
          if (_found.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Check the list',
                style: BBText.bodyStrong.copyWith(color: c.ink)),
            for (final item in _found)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _chosen.contains(item),
                onChanged: (on) => setState(
                    () => on! ? _chosen.add(item) : _chosen.remove(item)),
                title:
                    Text(item.name, style: BBText.body.copyWith(color: c.ink)),
                subtitle: item.foodId == null
                    ? Text('Not an ingredient our recipes use',
                        style: BBText.caption.copyWith(color: c.muted))
                    : null,
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _chosen.isEmpty ? null : _save,
              child: Text('Add ${_chosen.length} to my pantry'),
            ),
          ],
        ],
      ),
    );
  }
}
