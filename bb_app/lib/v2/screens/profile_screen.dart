import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/student_data.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';

/// Kitchen, diet and budget, and control over the saved data.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name =
      TextEditingController(text: context.read<BBAppState>().name);
  late final _budget = TextEditingController(
      text: context.read<BBAppState>().weeklyBudget.toStringAsFixed(0));

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  void _notify(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _export() async {
    final data = context.read<BBAppState>().toJson();
    try {
      await XFile.fromData(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
        mimeType: 'application/json',
        name: 'bargainbyte-data.json',
      ).saveTo('bargainbyte-data.json');
      if (mounted) _notify('Your data was saved as a file.');
    } catch (e) {
      debugPrint('[Profile] export failed: $e');
      if (mounted) {
        _notify('The file was not saved. Check that your browser allows '
            'downloads.');
      }
    }
  }

  Future<bool> _confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  static const _keepChoices = {
    null: 'Until I delete them',
    365: '1 year',
    90: '90 days',
  };

  final _keepField = GlobalKey<FormFieldState<int?>>();

  Future<void> _setKeepDays(int? days) async {
    final state = context.read<BBAppState>();
    final old = state.olderThan(days);
    final entries = old == 1 ? '1 older entry' : '$old older entries';
    if (old == 0 ||
        await _confirm(
            'Delete $entries?',
            'Meals and receipts older than ${_keepChoices[days]} are deleted '
                'now, and later ones when they reach that age. You cannot '
                'undo it.',
            'Delete $entries')) {
      state.setKeepDays(days);
    } else {
      _keepField.currentState?.reset();
    }
  }

  Future<void> _delete() async {
    final sure = await _confirm(
        'Delete all your data?',
        'This removes your classes, meals, pantry, saved recipes and settings '
            'from this device, and your anonymous account from the server. You '
            'cannot undo it.',
        'Delete everything');
    if (!sure || !mounted) return;
    final state = context.read<BBAppState>();
    final removed = await state.deleteEverything();
    if (!mounted) return;
    _name.clear();
    _budget.text = state.weeklyBudget.toStringAsFixed(0);
    _notify(removed
        ? 'Your data was deleted.'
        : 'Deleted from this device. The server did not respond, so its copy '
            'is deleted the next time you open BargainByte online.');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final rules = state.rules;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader('Profile',
                'Suggestions always follow your equipment, diet and allergens.'),
            _Group('About you', [
              TextField(
                controller: _name,
                maxLength: 30,
                decoration: const InputDecoration(
                    labelText: 'First name (optional)', counterText: ''),
                onChanged: state.setName,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<CampusBuilding>(
                value: state.home,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Where you usually start from'),
                items: [
                  for (final b in CampusBuilding.values)
                    DropdownMenuItem(value: b, child: Text(b.label)),
                ],
                onChanged: (b) => state.setHome(b!),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _budget,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Weekly food budget', prefixText: '\$ '),
                onChanged: (text) {
                  final dollars = double.tryParse(text);
                  if (dollars != null && dollars <= 1000) {
                    state.setWeeklyBudget(dollars);
                  }
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Dark theme',
                    style: BBText.body.copyWith(color: c.ink)),
                value: state.darkMode,
                onChanged: (_) => state.toggleDarkMode(),
              ),
            ]),
            _Group('Your kitchen', [
              Text(
                  'Choose what you can use. Housing rules vary, so check your '
                  'license agreement.',
                  style: BBText.body.copyWith(color: c.muted)),
              const SizedBox(height: 12),
              FilterRow(children: [
                for (final e in Equipment.values)
                  FilterChip(
                    label: Text(e.label),
                    selected: rules.equipment.contains(e),
                    onSelected: (on) => state.setRules(
                        equipment: on
                            ? {...rules.equipment, e}
                            : rules.equipment.difference({e})),
                  ),
              ]),
              TextButton(
                onPressed: rules.equipment.isEmpty
                    ? null
                    : () => state.setRules(equipment: {}),
                child: const Text('I have no appliances'),
              ),
            ]),
            _Group('Diet and allergens', [
              FilterRow(children: [
                for (final d in Diet.values)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: rules.diet == d,
                    onSelected: (_) => state.setRules(diet: d),
                  ),
              ]),
              const SizedBox(height: 16),
              Text('Leave out recipes with',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: 8),
              FilterRow(children: [
                for (final a in Allergen.values)
                  FilterChip(
                    label: Text(a.label),
                    selected: rules.avoid.contains(a),
                    onSelected: (on) => state.setRules(
                        avoid: on
                            ? {...rules.avoid, a}
                            : rules.avoid.difference({a})),
                  ),
              ]),
              const SizedBox(height: 12),
              Text(
                  'This checks listed ingredients only. It cannot promise that '
                  'food is free of an allergen, so read every label.',
                  style: BBText.caption.copyWith(color: c.muted)),
            ]),
            _Group('Your data', [
              Text(
                  'Your settings, classes, meals and pantry are kept in this '
                  'browser. If you add classes, they are also saved to the '
                  'BargainByte server under an anonymous ID. Your location is used only when you '
                  'ask for it on the map, and it is never saved. Your data is '
                  'not used to train any model. There is no tracking: the '
                  'counts on the Results page stay in this browser too.',
                  style: BBText.body.copyWith(color: c.muted)),
              const SizedBox(height: 14),
              DropdownButtonFormField<int?>(
                key: _keepField,
                value: state.keepDays,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Keep meals and receipts'),
                items: [
                  for (final MapEntry(:key, :value) in _keepChoices.entries)
                    DropdownMenuItem(value: key, child: Text(value)),
                ],
                onChanged: _setKeepDays,
              ),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 10, children: [
                OutlinedButton.icon(
                  onPressed: _export,
                  icon: const Icon(Icons.download_rounded, size: 20),
                  label: const Text('Download my data'),
                ),
                OutlinedButton.icon(
                  onPressed: state.taste.isEmpty
                      ? null
                      : () {
                          state.setTaste(const {});
                          _notify('Your feedback on suggestions was reset.');
                        },
                  icon: const Icon(Icons.restart_alt_rounded, size: 20),
                  label: const Text('Reset my suggestions'),
                ),
                OutlinedButton.icon(
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: const Text('Delete my data'),
                ),
              ]),
            ]),
            _Group('About BargainByte', [
              Text(
                  'A student project. CSUN does not run or endorse it. Dining '
                  'status comes from the CSUN app, weather from the National '
                  'Weather Service and Open-Meteo, satellite images from NASA '
                  'and NOAA, maps from OpenStreetMap, and nutrition from USDA '
                  'FoodData Central.',
                  style: BBText.body.copyWith(color: c.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final (label, url) in const [
                  (
                    'Source code',
                    'https://github.com/haroldflint63/BargainBite-v2'
                  ),
                  ('CSUN dining page', CsunDining.officialPage),
                ])
                  TextButton.icon(
                    onPressed: () => launchUrl(Uri.parse(url)),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(label),
                  ),
              ]),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title,
                    style: BBText.h2.copyWith(color: BBColors.of(context).ink)),
              ),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      );
}
