import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/models.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/deal_card.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BBAppState>().primeLoad();
      context.read<BBAppState>().refreshAiHint();
      context.read<BBAppState>().refreshWeather();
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
            _weatherStrip(state, c),
            const SizedBox(height: 16),
            _heroCard(state),
            const SizedBox(height: 24),
            Text('Today on campus',
                style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            if (state.initialLoad)
              _skeleton()
            else if (state.bestDealToday == null)
              const EmptyState(
                icon: Icons.search_rounded,
                title: 'Nothing to show',
                message: 'Pull down to refresh.',
              )
            else
              DealCard(
                deal: state.bestDealToday!,
                onTap: () => AIReasoningSheet.show(
                    context, state.bestDealToday!),
              ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
            const SizedBox(height: 24),
            Text('All campus picks',
                style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            if (state.initialLoad)
              Column(children: [
                _skeleton(),
                const SizedBox(height: 12),
                _skeleton(),
              ])
            else
              ...List.generate(
                state.visibleDeals.skip(1).take(4).length,
                (i) {
                  final d = state.visibleDeals.skip(1).take(4).toList()[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DealCard(
                      deal: d,
                      onTap: () => AIReasoningSheet.show(context, d),
                    )
                        .animate(delay: (80 * i).ms)
                        .fadeIn(duration: 360.ms)
                        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                  );
                },
              ),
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
            Text('BargainByte',
                style: BBText.h3.copyWith(color: c.ink)),
            Text('On-campus dining intelligence',
                style: BBText.caption.copyWith(color: c.muted)),
          ],
        ),
      ),
      IconButton(
        icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: c.muted),
        onPressed: () => context.read<BBAppState>().toggleDarkMode(),
      ),
    ]);
  }

  Widget _weatherStrip(BBAppState state, BBColors c) {
    final w = state.weather;
    if (w == null) {
      return Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Row(children: [
          const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Text('Checking Northridge weather…',
              style: BBText.caption.copyWith(color: c.muted)),
        ]),
      );
    }
    final picks = state.weatherSuggestions.take(3).join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.divider),
      ),
      child: Row(children: [
        Text(w.icon, style: const TextStyle(fontSize: 26)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${w.temperature}°F · ${w.condition}',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              Text('Good for: $picks',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BBText.caption.copyWith(color: c.muted)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _heroCard(BBAppState state) {
    return GlassCard(
      elevated: true,
      padding: const EdgeInsets.all(24),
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
              child: Text('CHEAPEST EAT TODAY',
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Row(children: [
              const Icon(Icons.auto_awesome_rounded,
                      color: BBTokens.csunGold, size: 16)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                    begin: const Offset(1, 1),
                    end: const Offset(1.18, 1.18),
                    duration: 1400.ms,
                    curve: Curves.easeInOut,
                  ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.aiHint,
                  style: BBText.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 12.5),
                ),
              ),
            ]),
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
