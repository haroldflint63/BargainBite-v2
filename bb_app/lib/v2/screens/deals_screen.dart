import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/models.dart';
import '../data/sample_data.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/deal_card.dart';
import '../widgets/responsive_grid.dart';

class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  bool _underFive = false;
  bool _highProtein = false;

  late final _search =
      TextEditingController(text: context.read<BBAppState>().query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    context.read<BBAppState>().setQuery('');
    setState(() => _underFive = _highProtein = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final deals = state.visibleDeals
        .where((d) =>
            (!_underFive || d.price < 5) &&
            (!_highProtein || d.proteinGrams >= Recipe.highProteinGrams))
        .toList();
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: PageList(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader('Deals', 'Low-cost meals at CSUN dining venues.'),
            GlassCard(
              borderColor: c.warn,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const DataTag(DataKind.demo),
                  Text(
                      'CSUN publishes no price list for apps. '
                      '${SampleData.notice}',
                      style: BBText.body.copyWith(color: c.ink)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SearchField(
              hint: 'Search by meal or venue',
              controller: _search,
              onChanged: state.setQuery,
            ),
            const SizedBox(height: 12),
            FilterRow(children: [
              for (final goal in MealGoal.values)
                ChoiceChip(
                  label: Text(switch (goal) {
                    MealGoal.highProtein => 'Most protein per dollar',
                    MealGoal.cheapest => 'Lowest price',
                    MealGoal.balanced => 'Most calories per dollar',
                  }),
                  selected: state.goal == goal,
                  onSelected: (_) => state.setGoal(goal),
                ),
              FilterChip(
                label: const Text('Under \$5'),
                selected: _underFive,
                onSelected: (on) => setState(() => _underFive = on),
              ),
              FilterChip(
                label: const Text('High protein'),
                selected: _highProtein,
                onSelected: (on) => setState(() => _highProtein = on),
              ),
            ]),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                  '${deals.length} ${deals.length == 1 ? 'meal' : 'meals'}',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
            ),
            const SizedBox(height: 12),
            if (deals.isEmpty)
              EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No meal matches',
                message: 'Try another word, or clear the filters.',
                actionLabel: 'Clear filters',
                onAction: _clear,
              )
            else
              ResponsiveGrid(children: [
                for (final d in deals)
                  DealCard(
                    key: ValueKey(d.id),
                    deal: d,
                    onTap: () => DealSheet.show(context, d),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}
