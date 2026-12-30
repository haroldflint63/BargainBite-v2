import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../data/student_data.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Records a meal the student ate, which is what savings are based on.
class LogMealPanel extends StatefulWidget {
  const LogMealPanel({super.key, this.recipe});

  final Recipe? recipe;

  static Future<void> show(BuildContext context, {Recipe? recipe}) =>
      showPanel(context, (_) => LogMealPanel(recipe: recipe));

  @override
  State<LogMealPanel> createState() => _LogMealPanelState();
}

class _LogMealPanelState extends State<LogMealPanel> {
  late final _name = TextEditingController(text: widget.recipe?.name);
  late final _paid = TextEditingController(
      text: widget.recipe?.estimatedCost?.toStringAsFixed(2));
  final _usual = TextEditingController();
  String _place = '';
  bool _dining = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _paid.dispose();
    _usual.dispose();
    super.dispose();
  }

  void _save() {
    final paid = parseDollars(_paid.text);
    final saysUsual = _usual.text.trim().isNotEmpty;
    final usual = saysUsual ? parseDollars(_usual.text) : null;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter what you ate.');
      return;
    }
    if (paid == null || (saysUsual && usual == null)) {
      setState(() => _error = 'Enter an amount in dollars, such as 4.50.');
      return;
    }
    final state = context.read<BBAppState>();
    final messenger = ScaffoldMessenger.of(context);
    final id = 'm${DateTime.now().microsecondsSinceEpoch}';
    state.logMeal(MealLog(
      id: id,
      name: _name.text.trim(),
      cents: paid,
      usualCents: usual,
      diningDollars: _dining,
      at: state.now(),
      recipeId: widget.recipe?.id,
      place: _place.trim().isEmpty ? null : _place.trim(),
    ));
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: const Text('Meal saved.'),
      action: SnackBarAction(
          label: 'Undo', onPressed: () => state.removeMealLog(id)),
    ));
  }

  /// Suggests campus places, but takes any name.
  Widget _where() => Autocomplete<String>(
        optionsBuilder: (value) {
          final text = value.text.trim().toLowerCase();
          if (text.isEmpty) return const [];
          return [
            for (final v in CsunDining.venues)
              if (v.name.toLowerCase().contains(text)) v.name,
          ].take(5);
        },
        onSelected: (name) => _place = name,
        fieldViewBuilder: (context, controller, focus, submit) => TextField(
          controller: controller,
          focusNode: focus,
          maxLength: 40,
          onChanged: (text) => _place = text,
          decoration: const InputDecoration(
              labelText: 'Where (optional)', counterText: ''),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final money = [FilteringTextInputFormatter.allow(RegExp(r'[\d.$]'))];
    const number = TextInputType.numberWithOptions(decimal: true);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Log a meal', style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            maxLength: 60,
            decoration: const InputDecoration(
                labelText: 'What you ate', counterText: ''),
          ),
          if (widget.recipe == null) ...[
            const SizedBox(height: 12),
            _where(),
          ],
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextField(
                controller: _paid,
                keyboardType: number,
                inputFormatters: money,
                decoration: InputDecoration(
                  labelText: 'What it cost',
                  prefixText: '\$ ',
                  helperText:
                      widget.recipe == null ? null : 'Our estimate. Edit it.',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _usual,
                keyboardType: number,
                inputFormatters: money,
                decoration: const InputDecoration(
                  labelText: 'What you usually pay',
                  prefixText: '\$ ',
                  helperText: 'Optional. Used to count savings.',
                  helperMaxLines: 2,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Paid with dining dollars',
                style: BBText.body.copyWith(color: c.ink)),
            value: _dining,
            onChanged: (on) => setState(() => _dining = on),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(error, style: BBText.body.copyWith(color: c.link)),
              ),
            ),
          GradientButton(label: 'Save meal', onPressed: _save),
        ],
      ),
    );
  }
}
