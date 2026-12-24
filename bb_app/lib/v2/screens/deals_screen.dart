import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/models.dart';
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

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final deals = state.visibleDeals
        .where((d) =>
            (!_underFive || d.price < 5) &&
            (!_highProtein || d.proteinGrams >= 20))
        .toList();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('On-campus deals', style: BBText.h1.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(
                '${deals.length} ${deals.length == 1 ? 'pick' : 'picks'} across CSUN dining',
                style: BBText.body.copyWith(color: c.muted)),
            const SizedBox(height: 16),
            _searchBar(context, state, c),
            const SizedBox(height: 12),
            _goalRow(context, state, c),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: const Text('Under \$5'),
                  selected: _underFive,
                  onSelected: (on) => setState(() => _underFive = on),
                ),
                FilterChip(
                  label: const Text('20 g+ protein'),
                  selected: _highProtein,
                  onSelected: (on) => setState(() => _highProtein = on),
                ),
                Text(
                  switch (state.goal) {
                    MealGoal.highProtein => 'Most protein per dollar first',
                    MealGoal.cheapest => 'Lowest price first',
                    MealGoal.balanced => 'Most calories per dollar first',
                  },
                  style: BBText.caption.copyWith(color: c.muted),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (deals.isEmpty)
              const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No matches',
                message: 'Try a different word or remove a filter.',
              )
            else
              ResponsiveGrid(children: [
                for (final (i, d) in deals.indexed)
                  DealCard(
                    deal: d,
                    onTap: () => AIReasoningSheet.show(context, d),
                  )
                      .animate(key: ValueKey(d.id), delay: (60 * i).ms)
                      .fadeIn(duration: 320.ms)
                      .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _searchBar(BuildContext context, BBAppState state, BBColors c) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.divider),
      ),
      child: Row(children: [
        Icon(Icons.search_rounded, size: 20, color: c.muted),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: state.setQuery,
            decoration: InputDecoration(
              hintText: 'Search deals or stores',
              hintStyle: BBText.body.copyWith(color: c.muted),
              border: InputBorder.none,
              isCollapsed: true,
            ),
            style: BBText.body.copyWith(color: c.ink),
          ),
        ),
        if (state.query.isNotEmpty)
          GestureDetector(
            onTap: () {
              _search.clear();
              state.setQuery('');
            },
            child: Icon(Icons.close_rounded, size: 18, color: c.muted),
          ),
      ]),
    );
  }

  Widget _goalRow(BuildContext context, BBAppState state, BBColors c) {
    return Row(
      children: MealGoal.values.map((g) {
        final active = state.goal == g;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: g != MealGoal.values.last ? 8 : 0),
            child: GestureDetector(
              onTap: () => state.setGoal(g),
              child: AnimatedContainer(
                duration: BBTokens.fast,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: active ? c.brand : c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? c.brand : c.divider),
                ),
                child: Column(children: [
                  Icon(g.icon, size: 18, color: active ? Colors.white : c.ink),
                  const SizedBox(height: 4),
                  Text(g.label,
                      style: BBText.caption.copyWith(
                          color: active ? Colors.white : c.ink,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
