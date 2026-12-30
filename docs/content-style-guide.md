# Content style guide

Rules for every word that a student sees, and for the documentation. When a rule and good sense disagree, choose what a tired student understands at first glance, and correct this page.

## Voice

BargainByte sounds like a helpful classmate who checks facts: plain, brief and honest.

| Do | Do not |
|---|---|
| Say what is true and how sure we are | Sell: "amazing", "smart", "powered by AI" |
| Use short, everyday words | Use words from the code: "payload", "sync", "null" |
| Say "you" and "your" | Say "the user" |
| Say what to do next | Blame: "You entered an invalid value" |
| Leave out what nobody needs | Explain the obvious, or say the same thing twice |

"We" stands for the project, and only where a decision or an estimate is ours: "our estimate". The app does not say "I", except in the assistant's answers.

## Words we use

| Use | For | Not |
|---|---|---|
| BargainByte | The product. One word, two capitals | BargainBite, Bargain Byte |
| campus | CSUN's Northridge campus | the university grounds |
| place | Somewhere to eat on campus | restaurant, vendor, venue |
| deal | A meal sold at a lower price | offer, promo |
| recipe | Something to cook | dish, except for the food itself |
| dorm-friendly | Needs no stove and no oven | dorm-safe, because dorm rules differ |
| appliance, equipment | What a kitchen has | gear, tools |
| pantry | Food the student has at home | inventory |
| grocery list | What to buy | shopping list |
| dining dollars | Money on a CSUN meal account | meal points |
| class | One course, or one meeting of it | event, block |
| meal plan | The week with meals | schedule |
| estimated hours | Opening hours that CSUN did not confirm for this moment | usual hours, planned hours |
| suggestion, recommended | What the ranking puts first | best, perfect |
| estimate, about | Any number that was not measured or looked up | approximately, circa |
| photo | A picture taken with a camera | image |

Name a control exactly as it reads on the screen, in bold in the documentation.

## Capital letters and punctuation

- Sentence case everywhere: "Add from a photo or barcode". Capitalize names: Campus Intelligence, Matador Mercado, OpenStreetMap.
- Page titles, buttons and labels have no period at the end. Sentences do, even in small messages.
- No exclamation marks. Good news is good without them.
- No "&" in our own text. Menu names keep theirs.
- Separate short facts in one line with a middle dot: "About $0.59 · 4 min".
- Write numbers as digits when they carry a unit or can be compared: "3 meals", "5 min".

## Buttons and links

- Start with a verb that says what happens: "Add class", "Save meal", "Delete my data". Not "OK", "Submit" or "Yes".
- The way out says what stays: "Keep it", "Cancel".
- Use the same name for the button, the panel that it opens and the message after it.
- "Delete" removes for good. "Remove" takes something off a list. "Clear" resets a field or an example.
- Links that leave the site say so to screen readers: "opens in a new tab".

## Messages

**Errors** say what happened, what still works, and what to do. They stay calm and specific.

| Instead of | Write |
|---|---|
| Error fetching data | The forecast is not available. Suggestions ignore the weather until it loads. |
| Invalid input | Enter a budget in dollars, such as 40. |
| Upload failed | This browser cannot open that photo. Try a JPEG, a PNG or a screenshot. |
| Location error | Your location is not available. Choose a starting building instead. |

**Empty lists** say why they are empty and offer one next step: "No saved recipes. Select the bookmark on a recipe to keep it here." with **Find a recipe**.

**Confirmations** name the result, not the event: "Overnight Protein Oats is planned for Wednesday, breakfast." Add **Undo** whenever it is possible.

**Questions before deleting** name what will be gone and what will not.

**Waiting** says what is happening: "Planning…", "Working on it…". Use the ellipsis only here.

## Numbers and units

| Kind | Format | Example |
|---|---|---|
| Prices | Dollars with two decimals | $4.25 |
| Budgets and averages | Whole dollars | $60, about $6 |
| Prices that are not looked up | With "about", or the label Estimated | About $0.59 |
| Food in recipes | U.S. cups, tablespoons, teaspoons, ounces | 2 tablespoons |
| Nutrition | Grams and calories, no decimals | 16 g protein, 207 calories |
| Walks | Minutes first, then feet or miles | 6 min, 0.3 mi |
| Weather | °F, mph, miles | 52°F, 10 mph |
| Sunlight | W/m², with a word for it | 128 W/m² of sunlight |
| Satellites and map data | Meters and kilometers, like the sources | 10 meters a pixel |
| Percentages | No decimals. One only when comparing models | 69% chance of rain |

Do not show more precision than the source has. Shade is rounded to 5%, because it is an estimate.

## Dates and times

- 12-hour clock without empty minutes: "9 AM", "9:30 AM". Ranges: "9 AM to 12 PM".
- Always campus time, wherever the student is.
- Days by name when they are near: "Today", "Tomorrow", "Wednesday". Otherwise month and day: "12/29". Add the year when it matters: "Seen on 12/15/2026".
- Live data shows the time it was read: "Updated at 10:46 AM".

## Words for accessibility

- Say what something is, not where it is or what color it has: "Select **Equipment**", not "the green button on the right".
- "Select" and "choose" work for every way of using a device. Say "tap" only for phone gestures.
- Describe a picture by what it shows: "Map of plant life. Lawns and playing fields are the greenest". Never start with "Image of".
- Write "wheelchair accessible" only when a source marks it so, and name the source.
- Name people first and needs plainly: "students with disabilities", "if you have an allergy". Not "suffers from".

## Recipes

1. The name says what it is and, if it matters, how it is made: "Microwave Mug Eggs".
2. The summary is one sentence with the main ingredients.
3. One action in each step, starting with a verb. At most two sentences.
4. Give a sign that food is done, not just a time: "until no liquid egg is left".
5. Name the appliance and the setting. Never leave a step for the reader to guess.
6. Meat, eggs and leftovers get a safe temperature from [FoodSafety.gov](https://www.foodsafety.gov/food-safety-charts/safe-minimum-internal-temperatures). Never make one up.
7. A substitution has to keep the recipe possible with the same equipment.
8. Photos and videos of similar dishes are labeled as similar.

## Answers from the assistant

- First sentence: the answer. Then at most a few lines of reasons.
- Only numbers from the app's data. If something is not known, say so.
- An allergy always gets the reminder to read labels and ask.
- "I can add this. Confirm it below." Never "I added this", because nothing changes before the student confirms.
- Weather and satellites: observed, forecast and estimated are different words. Use the right one.

The prompt repeats these rules, and code checks the ones that can be checked: see [AI guardrails](ai-guardrails.md).

## Weather and satellite data

| Say | When |
|---|---|
| Seen by satellite, Recent observation | It was measured, and the time is shown |
| Forecast | A weather model calculated it |
| Estimated | We worked it out, like shade |
| Historical | An older picture is used on purpose |
| Cached | An older copy, because the source did not answer |

- "Near real time" is allowed for clouds and sunlight. "Live" is not, because the newest picture is minutes to an hour old.
- Say what a value stands for. A sunlight value covers about 2 km, not one path.
- A satellite overhead does not mean a connection. Say so wherever both appear.
- Quote official alerts word for word, with their source.

## Never claim

- That food is **free of an allergen**, or safe for someone with an allergy.
- That a route is **safe, shaded or accessible**.
- That food **treats, cures or prevents** anything, or is "healthy" without saying in which way.
- That a price or an opening time is **certain**, unless the source confirmed it today.
- That results come from **real students**. Models and examples use invented data, and the page has to say so.
- **Savings, users or accuracy** that nobody measured.
- That CSUN, NASA, NOAA or any other source **works with or endorses** BargainByte.

## Documentation

- Write for the reader named at the top of the page. One page, one purpose.
- Start with what the reader gets, not with history.
- Prefer a table or a numbered list to a long paragraph.
- Separate what exists from what is planned.
- Numbers from an evaluation are copied by `scripts/results.mjs`, never typed.
- U.S. spelling. `cspell.json` lists the special words that are allowed and a few that are not.

<!-- cspell:ignore BargainBite -->
