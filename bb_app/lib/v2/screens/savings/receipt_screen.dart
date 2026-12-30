import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/food_names.dart';
import '../../data/money.dart';
import '../../data/student_data.dart';
import '../../nav.dart';
import '../../services/photo.dart';
import '../../services/receipt_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/amount_bars.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/page_region.dart';
import '../recipes/log_meal_panel.dart';

enum _Kind {
  groceries('Groceries'),
  meal('A meal out');

  const _Kind(this.label);
  final String label;
}

/// Reads a receipt from a photo. The student checks the result, then saves it
/// as groceries or as a meal.
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, this.service, this.choosePhoto});

  final ReceiptService? service;
  final Future<Photo?> Function(ImageSource source)? choosePhoto;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(ScreenRoute((_) => const ReceiptScreen()));

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late final _service = widget.service ?? ReceiptService();
  final _store = TextEditingController();
  final _total = TextEditingController();

  Uint8List? _image;
  ScannedReceipt? _receipt;
  _Kind _kind = _Kind.groceries;

  /// Lines to add to the pantry.
  final _forPantry = <ReceiptLine>{};
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _service.dispose();
    _store.dispose();
    _total.dispose();
    super.dispose();
  }

  static Future<Photo?> _choose(ImageSource source) =>
      Photo.choose(source, maxHeight: 2400);

  Future<void> _scan(ImageSource source) async {
    try {
      final photo = await (widget.choosePhoto ?? _choose)(source);
      if (photo != null && mounted) await _read(photo);
    } on UnusablePhoto catch (problem) {
      if (mounted) setState(() => _message = problem.message);
    }
  }

  Future<void> _read(Photo photo) async {
    setState(() {
      _image = photo.bytes;
      _receipt = null;
      _message = null;
      _busy = true;
    });
    final receipt = await _service.read(photo);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (receipt == null || receipt.lines.isEmpty) {
        _message = 'No prices could be read. Lay the receipt flat in good '
            'light and try again, or log the meal by hand.';
        return;
      }
      _receipt = receipt;
      _store.text = receipt.store ?? '';
      _total.text = ((receipt.printedTotal ?? receipt.linesCents) / 100)
          .toStringAsFixed(2);
      final foods = receipt.lines.where((line) => foodNamed(line.name) != null);
      _forPantry
        ..clear()
        ..addAll(foods);
      _kind = foods.length * 2 >= receipt.lines.length
          ? _Kind.groceries
          : _Kind.meal;
    });
  }

  void _save(ScannedReceipt receipt) {
    final cents = parseDollars(_total.text);
    final store = _store.text.trim();
    if (store.isEmpty || cents == null) {
      setState(() => _message = store.isEmpty
          ? 'Enter where you bought it.'
          : 'Enter the total in dollars, such as 12.40.');
      return;
    }
    final state = context.read<BBAppState>();
    final id = 'r${DateTime.now().microsecondsSinceEpoch}';
    switch (_kind) {
      case _Kind.groceries:
        state
          ..addReceipt(GroceryReceipt(
            id: id,
            store: store,
            cents: cents,
            at: state.now(),
            items: [for (final line in receipt.lines) line.name],
          ))
          ..addPantryItems([
            for (final line in _forPantry)
              if (foodNamed(line.name) case final food?)
                PantryItem(
                    name: food.label, foodId: food.id, source: 'receipt'),
          ]);
      case _Kind.meal:
        state.logMeal(MealLog(
          id: id,
          name: receipt.lines.length == 1
              ? receipt.lines.single.name
              : 'Meal at $store',
          place: store,
          cents: cents,
          at: state.now(),
        ));
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = context.read<AppNav>();
    Navigator.pop(context);
    final toPantry = _kind != _Kind.meal && _forPantry.isNotEmpty;
    messenger.showSnackBar(SnackBar(
      content: Text(_kind == _Kind.meal
          ? 'Meal saved.'
          : toPantry
              ? 'Receipt saved, and your pantry is up to date.'
              : 'Receipt saved.'),
      action: toPantry
          ? SnackBarAction(
              label: 'See recipes',
              onPressed: () =>
                  nav.open(AppPage.recipes, section: RecipeSection.pantry),
            )
          : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return PageRegion(
      title: 'Scan a receipt',
      child: Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
            excludeHeaderSemantics: true, // It has a heading already.
            title: const Heading('Scan a receipt', level: 1, style: BBText.h3)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: PageList(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                Text(
                  'The photo is sent to OCR.space to be read, and the lines '
                  'on it to Cohere to be sorted. BargainByte does not keep '
                  'it, and nothing is saved until you check the result.',
                  style: BBText.body.copyWith(color: c.muted),
                ),
                const SizedBox(height: 16),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _scan(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    label: const Text('Take a photo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _scan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 20),
                    label: const Text('Choose a photo'),
                  ),
                ]),
                if (_busy) ...[
                  const SizedBox(height: 20),
                  const LinearProgressIndicator(
                      semanticsLabel: 'Reading the receipt'),
                ],
                if (_image case final image?) ...[
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(BBTokens.r12),
                    child: Image.memory(image,
                        height: 260,
                        fit: BoxFit.contain,
                        semanticLabel: 'Your receipt',
                        errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                  ),
                ],
                if (_receipt case final receipt?) ..._review(c, receipt),
                if (_message case final message?) ...[
                  const SizedBox(height: 16),
                  ErrorText(message),
                  if (_receipt == null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => LogMealPanel.show(context),
                        child: const Text('Log a meal by hand'),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _review(BBColors c, ScannedReceipt receipt) => [
        const SizedBox(height: 24),
        const Heading('Check what was read'),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _store,
              maxLength: 40,
              decoration: const InputDecoration(
                  labelText: 'Where you bought it', counterText: ''),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _total,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Total paid',
                prefixText: '\$ ',
                helperText:
                    receipt.printedTotal == null ? 'Sum of the lines' : null,
              ),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        SegmentedSelector<_Kind>(
          options: _Kind.values,
          selected: _kind,
          labelBuilder: (k) => k.label,
          onChanged: (k) => setState(() => _kind = k),
        ),
        const SizedBox(height: 8),
        Text(
          _kind == _Kind.groceries
              ? 'Checked food goes to your pantry. Groceries are listed apart '
                  'from meals, because a meal you cook counts what its '
                  'ingredients cost.'
              : 'The total is added to your meals.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
        const SizedBox(height: 8),
        for (final line in receipt.lines) _line(c, line),
        if (receipt.printedSubtotal case final printed? when !receipt.addsUp)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'These lines add up to ${formatCents(receipt.linesCents)}, but '
              'the receipt says ${formatCents(printed)} before tax. A line or '
              'a discount may be missing.',
              style: BBText.body.copyWith(color: c.warn),
            ),
          ),
        const SizedBox(height: 16),
        GradientButton(
          label: _kind == _Kind.groceries ? 'Save groceries' : 'Save meal',
          onPressed: () => _save(receipt),
        ),
        const SizedBox(height: 32),
        if (receipt.categories.length > 1) ...[
          const Heading('Where the money went', style: BBText.h3),
          const SizedBox(height: 4),
          AmountBars([
            for (final (:category, :cents) in receipt.categories)
              (label: category, note: null, cents: cents),
          ]),
          const SizedBox(height: 12),
        ],
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          title: Text('All text that was read',
              style: BBText.body.copyWith(color: c.muted)),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CopyText(receipt.text,
                  style: BBText.caption.copyWith(color: c.muted)),
            ),
          ],
        ),
      ];

  Widget _line(BBColors c, ReceiptLine line) {
    final food = foodNamed(line.name);
    final label =
        line.quantity > 1 ? '${line.quantity} × ${line.name}' : line.name;
    final title = Text(label, style: BBText.body.copyWith(color: c.ink));
    final price = Text(formatCents(line.cents),
        style: BBText.bodyStrong.copyWith(color: c.ink));
    final forPantry = _kind == _Kind.groceries && food != null;
    final notes = [
      if (line.name.toLowerCase() != line.printed.toLowerCase())
        'Printed: ${line.printed}',
      if (forPantry) 'Pantry: ${food.label}',
    ];
    final subtitle = notes.isEmpty
        ? null
        : Text(notes.join(' · '),
            style: BBText.caption.copyWith(color: c.muted));
    if (!forPantry) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        // In line with the text beside the checkboxes.
        minLeadingWidth: 28,
        leading: _kind == _Kind.groceries ? const SizedBox(width: 28) : null,
        title: title,
        subtitle: subtitle,
        trailing: price,
      );
    }
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: _forPantry.contains(line),
      onChanged: (on) =>
          setState(() => on! ? _forPantry.add(line) : _forPantry.remove(line)),
      title: title,
      subtitle: subtitle,
      secondary: price,
    );
  }
}
