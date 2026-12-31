# Interview preparation

Questions that an interviewer could ask about BargainByte, with short answers and the file that proves each one. It is written for the person who presents the project. Say the answers in your own words, and open the file before the interview.

## Before the interview

- **Know the weak points first.** Read [Known limitations](known-limitations.md). Naming a limit before you are asked shows more judgment than any feature.
- **Say how it was built.** The commits name the AI assistant that wrote code with you. Expect the question, and be ready to explain and change any file without help.
- **Never add a number.** There are no users and no production traffic. Every result in [Benchmarks](benchmarks.md) is from a laptop, and the page says on which data.
- **Practice the demo.** `/demo` takes 90 seconds and needs no key. `/engineering` shows the measurements.

## The project in one minute

> BargainByte helps CSUN students eat on a small budget. It plans meals around classes, finds recipes that fit a dorm kitchen, and suggests walks in the shade. The interesting part is trust. A language model picks tools and writes the answer, but ordinary code owns the facts: it checks every price and number, enforces allergies and equipment, and asks before it changes anything. Most calculations run in the browser, so they are fast, private and free to operate.

## Satellites and geography

### Why are satellite observations useful here?

They show what a forecast only predicts. The weather model may say "partly cloudy" while a cloud bank covers campus. A satellite measures the light that is reflected, and that gives the sunlight on the ground for the last hours. The app uses it where it changes a decision: a detour for shade is worth it only when direct sunlight is strong.

It did not help everywhere. Adding it to the food ranking moved the result from 22.1% to 22.2%, so it was left out.

*Show:* `campus/walk_planner.dart`, [Satellite data](satellite-intelligence.md)

### What are spatial and temporal resolution?

Spatial resolution is the size of one pixel on the ground, and temporal resolution is the time between two pictures. You rarely get both. GOES hangs above one spot, so it sees Southern California every few minutes, with about 2 km per value. Sentinel-2 flies low, so it shows single lawns at 10 m, but passes only every few days, and clouds may hide the ground.

That decides the use: GOES for "now", Sentinel-2 for a map of plants that changes slowly. A 2 km value cannot say anything about one path, and the page says so.

### How is NDVI calculated?

Leaves absorb red light and reflect near-infrared: `(NIR - red) / (NIR + red)`. The formula is the easy part. The mistakes are in the data: Sentinel-2 stores reflectance with an offset of 1,000 since 2022, and some archives have already removed it. Subtracting it twice shifts every value. The script checks which kind it has, removes clouds with ESA's mask, and stops if a value falls outside -1 to 1.

NDVI measures greenness, not shade. A lawn scores high and gives none.

*Show:* `tools/satellite/ndvi.py` and its tests

### Which coordinate systems are involved?

Positions are latitude and longitude (WGS 84). Degrees are not meters: at 34° north, a degree of longitude is 17% shorter than one of latitude. For distances the app moves the origin to a corner of campus and treats the ground as flat, which is less than 0.5% off over 2 km. Sentinel scenes come in UTM zone 11 and map tiles in Web Mercator, which stretches distances away from the equator and is only used for drawing.

*Show:* `campus/campus_map.dart`, `tools/campus/test_campus.py`

### How does a PostGIS index work, and why is there none?

A GiST index stores the bounding boxes of shapes in a tree. A query such as "places within 500 m" first throws out boxes that cannot match and then checks the exact shapes of the few that remain. `ST_DWithin` can use the index, while comparing `ST_Distance` with a number cannot.

BargainByte has 22 places and 5,886 path segments. They fit in a 341 KB file and are searched in under a millisecond on the device. A database would add a network request and gain nothing. With many campuses or shared, changing data, I would move to PostGIS. [ADR 5](adr/0005-routing-in-the-browser.md)

### How does the route search work?

A\* on the network of footpaths. The estimate is the straight line to the goal. For the shadiest route, the cost of a segment is its length times the sunlight that lands on the walker, so the estimate has to be multiplied by the lowest possible cost of a meter. Otherwise it could be too high, and A\* would no longer guarantee the best route.

*Follow-up:* "How do you know it is right?" The shortest routes are compared with a table that a separate Dijkstra program made in Python, and each choice has to be the best at what it promises.

*Show:* `campus/route_finder.dart`, `campus_map_test.dart`

## Search and language models

### What is hybrid retrieval, and why is it not used?

It merges keyword results (BM25) with vector results, often by rank, so that exact names and similar meanings both count. I built it and measured it: it found 82% of the right recipes in the first five, against 86% for vectors alone. With 100 short recipes, many requests share no word with the answer, so the keyword list mostly added wrong ones. A reranker did not fix that. The simpler version won and stayed. BM25 remains as the fallback without a connection.

*Show:* `evals/search_eval_test.dart`, [Recipe search](rag-pipeline.md#what-was-tried)

### Where does search by meaning fail?

It ignores "no". A vector says what a text is about, and "no peanuts" is about peanuts, so the first five results were five peanut dishes. An example meant for the README exposed it. With 20 requests of that kind, 68 of the first 100 results broke the request.

Now code reads such words first and turns them into filters, and only the rest is compared by meaning. To test it on sentences that it was not built for, a language model wrote 60 more, and the first version read 56 correctly. A model could also rewrite every request, but that costs a call and a wait for each search, and it does not work offline.

*Show:* `search/search_request.dart`, `search_request_test.dart`, [ADR 12](adr/0012-read-exclusions-in-code.md)

### How would a vector database fit in?

It stores vectors with an approximate index such as HNSW, a graph in which a search walks toward closer neighbors. That trades a little accuracy for speed when there are millions of vectors. Here there are 100, so comparing with all of them is exact and takes under a millisecond. The vectors are a 100 KB file next to the function.

I would change that at some 10,000 recipes, or when recipes change while the app runs. pgvector would come first, because PostgreSQL is already there and can filter in the same query. [ADR 4](adr/0004-no-vector-database.md)

### How do you prevent hallucinations?

You cannot prevent them in the model, so the design does not depend on it:

1. Facts come from tools, not from the model's memory.
2. Code compares every price and number in the draft with what the tools returned.
3. A draft that fails goes back once with the reasons. After a second failure the app writes the answer itself.
4. What a student loses the most by, allergies and emergencies, never depends on the model.

*Follow-up:* "What still gets through?" A wrong sentence without a number, such as where a café is. The page lists it.

*Show:* `agent/guardrails.dart`, `agent/dining_agent.dart`

### Why plain code for guardrails, and not a second model?

A second model costs time and money and can be wrong in the same way as the first. A rule is fast, gives the same result each time, and can be tested: 377 sentences run with every change. The price is that rules only find what somebody thought of.

### What about prompt injection?

Assume that it works, and limit what it can reach. The model has no tool that sends data, opens an address or runs code. Changes need a confirmation. An answer with a link is not shown. What remains is a wrong sentence on the student's own screen.

## Ranking and models

### How do you deal with cold start?

There is no history for a new student, so the model does not need one. It scores the food and the moment: price, protein, walk, time, weather. Feedback then moves six weights on the device, in small steps with a limit. There are also no other students to learn from, and the page says that the weights came from simulated choices.

### Why a linear model?

It was compared with gradient boosting and LightGBM. All learned models were within each other's uncertainty, so accuracy could not decide. The linear one has 13 weights, runs in the browser, and its parts are the exact reasons that "Why recommended?" shows. [ADR 8](adr/0008-choice-model-for-ranking.md)

### How did you evaluate it?

With choices of students that the model never saw, split by student, because choices of one person are alike. The intervals come from resampling students, not choices. The comparison includes simple rules, and that was the useful part: "Nearest first" gets 20.6% and the model 22.1%, with overlapping intervals. On this data I cannot claim that the model is better than that rule.

*Follow-up:* "So why ship it?" It explains itself, it respects goals that a distance rule ignores, and it is a place to learn from real choices, if students agree to that.

*Show:* `tools/ml/train.py`, [Machine learning](machine-learning.md)

### What is the optimization problem?

Choose a recipe for each meal so that the bill for whole packages is as low as possible, with limits on protein, calories, repeats and equipment. Because a jar is bought once and used many times, the cost of one meal depends on the others. That makes it an integer program and not a sort.

An exact solver (OR-Tools CP-SAT) needs seconds and does not run in the browser. Simulated annealing does, in about 53 ms. The solver is the referee: on 19 generated requests that had a solution, annealing found the lowest bill every time.

*Show:* `planner/budget_planner.dart`, `tools/optimizer/exact.py`

## Systems

### Is there any event processing?

Not in the sense of Kafka, and that is on purpose: one student's device produces a few events an hour. Three small parts use the same ideas:

- The assistant returns a stream of events, so the screen shows each lookup as it happens.
- Classes are sent to the server as "make the server equal to the device", not as single changes. Sending twice does no harm, and the order does not matter.
- A failing service is left alone for a while (circuit breaker), and the wait that it asks for is respected.

A message broker would make sense for alerts to thousands of students: one event from the weather service, many deliveries, retries for each.

### How would it scale?

Most of the work already happens on the students' devices, and the files come from a CDN. The first limit is the free plan of the AI provider, 100 requests a day for each model. After that come the request limits, which each copy of the function counts in its own memory. A shared counter such as Redis would fix that. The database holds a few rows per student and is not on the critical path.

There was no load test, so I have no number for it.

*Show:* [Deployment](deployment.md#growing), `infra/aws`

### Which tradeoffs did privacy and cost cause?

| Choice | Gained | Paid with |
|---|---|---|
| Data stays in the browser | No account, no personal data to lose | No second device, no usage numbers |
| Calculations on the device | No server cost, works offline | A larger download |
| Provider keys only on the server | Keys cannot leak from the app | One more hop, and limits to protect it |
| Free plans for AI | No cost | 100 requests a day, so every feature needs a fallback |
| No error reporting service | No data about students leaves | Bugs in browsers stay unknown until reported |

### What happens when a service is down?

Every outside service can fail, and each has an answer: another model, keywords instead of vectors, a saved copy with its age, or a sentence that says what is missing. The browser tests run with all services blocked, so this path is tested more often than the normal one.

*Show:* `e2e/without_services.spec.mjs`, [Architecture](architecture.md#when-something-fails)

## Questions about you

Prepare a true story of your own for each. These are places in the project to start from:

| Question | Where to look |
|---|---|
| A bug that was hard to find | The assistant's tests passed only at night, because its tools and the app used two different clocks. Now there is one, on campus time |
| A test that failed only now and then | The offline test. The start page could be stored before the other files, and then the app never got past its loading screen without a connection. Now that page is stored last. [ADR 11](adr/0011-own-service-worker.md) |
| Something that did not work | Satellite data in the ranking, hybrid search, WebAssembly (it did not start within two minutes) |
| A decision you would change | Flutter for a public website: the first visit is slow. [ADR 1](adr/0001-flutter-for-the-web.md) |
| How you handle security | Keys, prompts and limits are on the server. Photos lose their location before they are sent. The database checks every row |
| What you would do next | Test it with ten students, before writing any more code |
