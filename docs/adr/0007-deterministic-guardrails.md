# 7. Check answers with code, not with a model

**Status:** Accepted on December 29, 2026.

## Context

A language model writes the assistant's answers. Such a model can state a price, a distance or a promise that nothing supports, in the same confident tone as a fact. A wrong price is harmful in an app about small budgets. A wrong statement about an allergy is worse.

## Decision

Treat what the model writes as a draft. Ordinary code compares it with the facts that the tools returned, and looks for promises that nobody can keep. A draft that fails goes back once with the reasons. If it fails again, the app writes the answer from the facts.

Emergencies never reach the model.

## Alternatives considered

| Option | Why not |
|---|---|
| Better instructions only | They help, but nothing guarantees that a model follows them |
| A second model as a judge | Slower, costs quota, and can be wrong in the same way |
| Show only lists from the database | Safe, and exactly what the fallback does. It cannot answer "Is it a good time to walk?" |
| Force a fixed output format | Guarantees the form, not the truth |

## Consequences

- Every rejected answer has a reason that can be tested and corrected.
- Correct answers with unusual wording are sometimes rejected. The student then gets a plainer answer.
- Wrong statements without a number get through: see [what the checks miss](../ai-guardrails.md#what-the-checks-miss).
- The checks understand English only.

## Validation

377 sentences, each marked as fine or wrong, run with every change. 30 questions run against the real model by hand: see [Evaluation](../evaluation.md).
