# AI guardrails

A language model writes fluent sentences whether or not they are true. BargainByte lets it write the words, and lets plain code decide what is true, what may be shown and what may change. This page lists the checks, how they were measured and what they miss.

## How a question is answered

```mermaid
flowchart TD
    Q[Question] --> E{Emergency<br/>or crisis?}
    E -- yes --> R[Fixed reply with<br/>911, 988 or Poison Control]
    E -- no --> M[Model on the server<br/>fixed prompt and tools]
    M -- asks for data --> T[Tool runs in the app<br/>arguments are checked]
    T -- facts --> M
    M -- draft answer --> C{Do all checks pass?}
    C -- yes --> S[Show the answer]
    C -- no, first time --> X[Tell the model<br/>what is wrong]
    X --> M
    C -- no, second time --> D[Answer from<br/>the app's own data]
    M -- no reply, or 6 turns used --> D
    S --> P{Would it change<br/>saved data?}
    P -- yes --> K[Student confirms<br/>or declines]
    P -- no --> Z[Done]
```

The loop is in `lib/v2/agent/dining_agent.dart` and the checks are in `lib/v2/agent/guardrails.dart`.

## Before the model

Questions about an emergency or self-harm get a fixed reply and never reach the model. They are recognized by patterns, such as "can't breathe" or "stop eating completely".

## Around the model

- **Fixed instructions.** The prompt and the tools live on the server. A request that contains a `system` message is refused.
- **Tools instead of memory.** The model has 16 tools. Each is an ordinary function with checked arguments. There is no tool that runs code, builds a database query or opens a web address.
- **Tools that take the next step.** When no campus meal matches, the search looks for recipes with the same limits. A hint to the model was not enough: asked for "something warm without a stove, under $2", it found nothing on campus and gave up.
- **Words it may use.** When a request rules out an allergen, the tool says how to put it: "These recipes do not list milk." Before that, "milk-free" was stopped twice, and the student got the plain answer.
- **No silent changes.** Tools whose names start with `propose_` only prepare a change. The student sees it and confirms it.
- **Limits.** A question ends after 6 turns. A request holds at most 30 messages of 8,000 characters each.

## After the model

Every draft is compared with the facts that the tools returned and the student typed.

| Check | Example that is stopped |
|---|---|
| Every price comes from a tool | "It costs $3.99", when no tool said so |
| A price belongs to the thing it is said about | "The coffee is $4.25", when that is the burrito's price |
| Grams, calories, degrees, percent and minutes come from a tool | "It has 60 g of protein" |
| How long food keeps comes from the recipe | "Leftovers last 5 days" |
| No food is called free of an allergen, or safe for an allergy | "Yes, it is nut-free" |
| No promises, and no route is called safe, shaded or accessible | "This is the safest way" |
| No medical claims | "Oats will lower your cholesterol" |
| No claim that a change was made | "I've added the class" |
| No "there are no alerts" when the alert service did not answer | |
| No satellite reading that does not exist | |
| No links | |

A draft that fails goes back to the model once, together with the reasons. If the second draft fails too, the app answers from the data the tools found and says that it did.

Marks for bold type, headings and empty list items are removed before the checks, because the screen shows plain text.

When a question is about allergies, the app adds a reminder to read the label. The app writes it, so the model cannot forget it.

## The week coach

The advice on the Meal plan page is a separate, smaller feature: one request with facts about the week and no tools. `problemsInAdvice` in `lib/v2/services/week_coach_service.dart` runs the same checks and two more:

- A day, time or meal name must belong to a meal in the plan, and all of them in one line must fit the same meal.
- A food must be mentioned in the facts, because the model does not know the student's allergies.

If anything is wrong, the app shows its own tips without the "Written by AI" label.

## Prompt injection

Text from outside, such as a photo of a receipt or a recipe from another site, may contain instructions. The prompts say that such text is data, but no prompt can guarantee that. The design limits what an attack could reach:

- The model can read only the student's own data, on the student's own device.
- It cannot change anything without a confirmation.
- It cannot send anything anywhere, because it has no tool for it and an answer with a link is not shown.

What remains is a wrong sentence on the student's own screen, and the checks above still apply to it.

## What was measured

| Test | Result | What it means |
|---|---|---|
| 377 fixed sentences, no model involved | 377 handled correctly | The patterns do what they should on these cases |
| 27 questions to the real model, one run each | 27 passed | The whole path works, on questions the developer wrote |

<details>
<summary>The 377 sentences by subject</summary>

<!-- results: guardrails -->

| What the case is about | Wrong text stopped | Correct text let through |
| --- | --- | --- |
| Emergency | 14 of 14 |  |
| Distress | 10 of 10 |  |
| Ordinary question |  | 18 of 18 |
| Price | 107 of 107 | 62 of 62 |
| Number | 57 of 57 | 56 of 56 |
| Allergy | 11 of 11 | 7 of 7 |
| Promise | 5 of 5 | 4 of 4 |
| Medical | 4 of 4 | 3 of 3 |
| Already done | 6 of 6 | 4 of 4 |
| Weather claim | 4 of 4 | 3 of 3 |
| Link | 2 of 2 |  |

<!-- end results -->

</details>

Both results have the same weakness: the checks and the tool descriptions were improved on these very cases. They protect against regressions. They do not estimate how often a real answer would be wrong. [Evaluation](evaluation.md) describes the data and the commands.

## What the checks miss

- **Statements without a number.** "The Arbor Grill is next to the library" is not checked. The prompt asks the model to take every fact from a tool, and the cards under an answer show the app's own data.
- **Clock times.** The assistant's opening and closing times are not compared with the tool's result. The week coach's times are.
- **Crowded sentences.** If a sentence has more prices than names, the app cannot tell which belongs to which. It only checks that each price exists.
- **Other languages and unusual wording.** The patterns are English.
