import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/deal_card.dart';
import '../widgets/responsive_grid.dart';
import 'home/next_meal_card.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen(
      {super.key, required this.onAsk, required this.onOpenPlan});

  /// Opens the assistant.
  final VoidCallback onAsk;
  final VoidCallback onOpenPlan;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<BBAppState>();
      state.primeLoad();
      state.refreshForecast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _header(c, isDark),
            const SizedBox(height: 12),
            _askBar(c),
            const SizedBox(height: 12),
            // Loads after the page, so it opens instead of jumping in.
            AnimatedSize(
              duration: BBTokens.med,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _forecastStrip(state, c),
            ),
            const SizedBox(height: 16),
            ResponsiveGrid(children: [
              _heroCard(state),
              NextMealCard(
                plan: state.weekPlan,
                now: DateTime.now(),
                onTap: widget.onOpenPlan,
              )
                  .animate(delay: 80.ms)
                  .fadeIn(duration: 380.ms)
                  .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
            ]),
            const SizedBox(height: 24),
            Text('More on campus', style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            if (state.initialLoad)
              ResponsiveGrid(children: [_skeleton(), _skeleton()])
            else
              ResponsiveGrid(children: [
                for (final (i, d) in state.otherDeals.take(6).indexed)
                  DealCard(
                    deal: d,
                    onTap: () => AIReasoningSheet.show(context, d),
                  )
                      .animate(key: ValueKey(d.id), delay: (80 * i).ms)
                      .fadeIn(duration: 360.ms)
                      .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _header(BBColors c, bool isDark) {
    return Row(children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: BBTokens.csunRed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BargainByte', style: BBText.h3.copyWith(color: c.ink)),
            Text('On-campus dining intelligence',
                style: BBText.caption.copyWith(color: c.muted)),
          ],
        ),
      ),
      IconButton(
        tooltip: isDark ? 'Use light theme' : 'Use dark theme',
        icon: AnimatedSwitcher(
          duration: BBTokens.med,
          transitionBuilder: (icon, turn) => RotationTransition(
            turns: Tween(begin: 0.6, end: 1.0).animate(turn),
            child: FadeTransition(opacity: turn, child: icon),
          ),
          child: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            key: ValueKey(isDark),
            color: c.muted,
          ),
        ),
        onPressed: () => context.read<BBAppState>().toggleDarkMode(),
      ),
    ]);
  }

  Widget _askBar(BBColors c) => Semantics(
        button: true,
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          radius: BBTokens.r16,
          onTap: widget.onAsk,
          child: Row(children: [
            Icon(Icons.auto_awesome_rounded, size: 18, color: c.brand),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Ask: what can I eat for under \$5?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BBText.body.copyWith(color: c.muted)),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: c.muted),
          ]),
        ),
      );

  Widget _forecastStrip(BBAppState state, BBColors c) {
    final forecast = state.forecast;
    if (forecast == null) return const SizedBox(width: double.infinity);
    final rain = forecast.nextRain(DateTime.now().hour);
    return Row(children: [
      Icon(forecast.icon, size: 18, color: c.muted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          '${forecast.temperature}°F, ${forecast.condition.toLowerCase()} on '
          'campus. '
          '${rain == null ? 'No rain expected today.' : 'Rain likely around ${formatHour(rain)}.'}',
          style: BBText.body.copyWith(color: c.muted),
        ),
      ),
    ]).animate().fadeIn(duration: BBTokens.med);
  }

  Widget _heroCard(BBAppState state) {
    final best = state.bestDealToday;
    return GlassCard(
      elevated: true,
      onTap: best == null ? null : () => AIReasoningSheet.show(context, best),
      padding: const EdgeInsets.all(20),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [BBTokens.csunRed, BBTokens.csunRedDeep],
      ),
      borderColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('BEST VALUE TODAY',
                  style: BBText.overline.copyWith(color: Colors.white)),
            ),
            const Spacer(),
            const Icon(Icons.trending_down_rounded,
                color: Colors.white70, size: 18),
          ]),
          const SizedBox(height: 14),
          state.initialLoad || state.bestDealToday == null
              ? const SkeletonBox(width: 200, height: 44, radius: 8)
              : Text(
                  '\$${state.bestDealToday!.price.toStringAsFixed(2)}',
                  style: BBText.display.copyWith(
                    color: Colors.white,
                    fontSize: 52,
                    height: 1,
                  ),
                )
                  .animate()
                  .fadeIn(duration: 420.ms)
                  .slideY(begin: 0.15, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: 6),
          Text(
            state.bestDealToday == null
                ? 'Loading\u2026'
                : '${state.bestDealToday!.name} \u00b7 ${state.bestDealToday!.store.name}',
            style: BBText.bodyStrong.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 10),
          if (best != null)
            Text(
              '${best.proteinGrams} g protein · ${best.calories} calories',
              style: BBText.body.copyWith(color: Colors.white),
            ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 380.ms)
        .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _skeleton() => GlassCard(
        child: Row(children: const [
          SkeletonBox(width: 56, height: 56, radius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 180, height: 14),
                SizedBox(height: 8),
                SkeletonBox(width: 120, height: 12),
              ],
            ),
          ),
        ]),
      );
}
