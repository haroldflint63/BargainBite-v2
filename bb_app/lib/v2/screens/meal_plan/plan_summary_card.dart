import 'package:flutter/material.dart';

import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/motion.dart';

/// Weekly cost at a glance, split into cash and dining dollars.
class PlanSummaryCard extends StatelessWidget {
  const PlanSummaryCard({
    super.key,
    required this.plan,
    required this.diningBalance,
  });

  final WeekPlan plan;
  final double diningBalance;

  @override
  Widget build(BuildContext context) {
    final dining = plan.diningDollarCost;
    final remaining = diningBalance - dining;
    final pct =
        diningBalance == 0 ? 0.0 : (dining / diningBalance).clamp(0.0, 1.5);
    return GlassCard(
      elevated: true,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [BBTokens.matadorBlack, Color(0xFF1F2026)],
      ),
      borderColor: Colors.transparent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('THIS WEEK',
                style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const SizedBox(width: 8),
            Expanded(
                child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color:
                                BBTokens.successGreen.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.school_rounded,
                                size: 12, color: BBTokens.successGreen),
                            const SizedBox(width: 4),
                            Text(
                                '${plan.meals.length} meals · ${plan.dormMeals.length} cooked',
                                style: const TextStyle(
                                    color: BBTokens.successGreen,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800)),
                          ]),
                        )))),
          ]),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedMoney(plan.totalCost,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                            height: 1,
                          )))),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('total / wk',
                    style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: _miniStat(
                icon: Icons.payments_rounded,
                label: 'Cash',
                value: plan.cashCost,
                color: const Color(0xFF7B61FF),
              ),
            ),
            Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: _miniStat(
                icon: Icons.credit_card_rounded,
                label: 'Matador \$',
                value: dining,
                color: const Color(0xFFE85D2C),
              ),
            ),
            Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: _miniStat(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Left',
                value: remaining,
                color: remaining >= 0
                    ? BBTokens.successGreen
                    : Colors.orangeAccent,
              ),
            ),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: pct),
              duration: BBTokens.slow,
              curve: Curves.easeOutCubic,
              builder: (context, shown, _) => LinearProgressIndicator(
                value: shown,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation(
                  remaining >= 0 ? const Color(0xFFE85D2C) : Colors.orange,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Matador / dining \$ used: ${(pct * 100).round()}% of \$${diningBalance.toStringAsFixed(0)}',
            style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
                fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required IconData icon,
    required String label,
    required double value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6)),
          ]),
          const SizedBox(height: 4),
          AnimatedMoney(value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1,
              )),
        ],
      ),
    );
  }
}
