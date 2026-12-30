import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../nav.dart';
import '../../agent/agent_tools.dart';
import '../../agent/ask_controller.dart';
import '../../agent/dining_agent.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/deal_card.dart';
import '../../widgets/motion.dart';
import '../../widgets/responsive_grid.dart';
import '../recipes/grocery_list.dart';
import '../recipes/recipe_card.dart';

/// One question, the lookups it needed, and its answer.
class AskTurnView extends StatelessWidget {
  const AskTurnView({super.key, required this.turn, required this.onDecide});

  final AskTurn turn;
  final void Function(ProposedAction action, bool accept) onDecide;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final answer = turn.answer;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(left: 48, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: c.brand,
                borderRadius: BorderRadius.circular(BBTokens.r20),
              ),
              child: Semantics(
                container: true,
                header: true,
                headingLevel: 2,
                child: Text(turn.question,
                    style: BBText.body.copyWith(color: Colors.white)),
              ),
            )
                .animate()
                .fadeIn(duration: BBTokens.fast)
                .slideY(begin: 0.4, end: 0, curve: Curves.easeOutCubic),
          ),
          for (final step in turn.steps) _step(c, step),
          if (answer == null)
            Semantics(
              liveRegion: true,
              child: Text('Working on it…',
                      style: BBText.body.copyWith(color: c.muted))
                  .animate(onPlay: loopMotion)
                  .shimmer(duration: 1200.ms, color: c.divider),
            )
          else
            ..._answer(context, c, answer),
        ],
      ),
    );
  }

  Widget _step(BBColors c, ToolUsed step) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          const Icon(Icons.check_circle_rounded,
                  size: 15, color: BBTokens.successGreen)
              .animate()
              .scaleXY(
                  begin: 0, duration: BBTokens.med, curve: Curves.easeOutBack),
          const SizedBox(width: 6),
          Expanded(
            child: Text(step.summary,
                style: BBText.caption.copyWith(color: c.muted)),
          ),
        ]).animate().fadeIn(duration: BBTokens.fast),
      );

  List<Widget> _answer(BuildContext context, BBColors c, AgentAnswer answer) {
    return [
      const SizedBox(height: 4),
      CopyText(answer.text,
              liveRegion: true,
              style: BBText.body
                  .copyWith(color: c.ink, fontSize: 15.5, height: 1.5))
          .animate()
          .fadeIn(duration: BBTokens.med),
      if (answer.note case final note?) ...[
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 18, color: c.warn),
          const SizedBox(width: 8),
          Expanded(
              child: Text(note, style: BBText.body.copyWith(color: c.ink))),
        ]),
      ],
      const SizedBox(height: 8),
      Text(
        switch (answer.source) {
              AnswerSource.model => 'AI answer. Prices and numbers checked.',
              AnswerSource.fallback => 'From the app, not AI.',
              AnswerSource.safety => 'Fixed reply, not AI.',
            } +
            (answer.meals.isEmpty ? '' : ' Campus prices are examples.'),
        style: BBText.caption.copyWith(color: c.muted),
      ),
      for (final (i, meal) in answer.meals.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: DealCard(
            deal: meal,
            onTap: () => DealSheet.show(context, meal),
          ),
        )
            .animate(delay: (100 + 70 * i).ms)
            .fadeIn(duration: BBTokens.med)
            .slideY(begin: 0.1, end: 0, curve: Curves.easeOutCubic),
      if (answer.recipes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: ResponsiveGrid(minColumnWidth: 260, children: [
            for (final recipe in answer.recipes.take(3))
              RecipeCard(
                key: ValueKey(recipe.id),
                recipe: recipe,
                onTap: () => context.read<AppNav>().openRecipe(recipe.id),
              ),
          ]),
        ),
      if (answer.groceries case final plan?)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: GroceryList(plan),
        ),
      for (final action in answer.actions) _proposal(c, action),
    ];
  }

  Widget _proposal(BBColors c, ProposedAction action) {
    final decision = turn.decisions[action];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GlassCard(
        borderColor: decision == null ? c.link : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(action.description,
                style: BBText.bodyStrong.copyWith(color: c.ink)),
            const SizedBox(height: 10),
            if (decision == null)
              Row(children: [
                FilledButton(
                  onPressed: () => onDecide(action, true),
                  child: const Text('Confirm'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => onDecide(action, false),
                  child: Text('Cancel', style: TextStyle(color: c.muted)),
                ),
              ])
            else
              Row(children: [
                if (decision) ...[
                  const Icon(Icons.check_circle_rounded,
                          size: 18, color: BBTokens.successGreen)
                      .animate()
                      .scaleXY(
                          begin: 0,
                          duration: BBTokens.med,
                          curve: Curves.easeOutBack),
                  const SizedBox(width: 6),
                ],
                Text(decision ? 'Done. Your plan is updated.' : 'Cancelled.',
                    style: BBText.caption.copyWith(color: c.muted)),
              ]),
          ],
        ),
      ),
    );
  }
}
