# Recipe search and retrieval

BargainByte retrieves first and writes second. The assistant may only state facts that a tool returned, and recipes are the facts that need a search engine. This page explains how "warm soup without a stove" finds the right recipes, and why there is no vector database.

## From question to answer

```mermaid
sequenceDiagram
    autonumber
    participant S as Student
    box Browser
    participant A as App
    end
    box Our server
    participant F as API function
    end
    box External services
    participant P as Pinecone
    participant G as Groq
    end
    S->>A: "Something warm without a stove"
    A->>F: /api/ai/agent: the question
    F->>G: Fixed prompt, 16 tools, the question
    G-->>A: Call search_recipes("warm, no stove")
    A->>A: Turn "no stove" into a rule, keep "warm"
    A->>F: /api/ai/semantic: "warm"
    F->>P: Turn the query into a vector
    P-->>F: 1,024 numbers
    F-->>A: Every recipe id, closest first
    A->>A: Remove recipes that break a rule
    A->>F: /api/ai/agent: the question and the recipes
    F->>G: The same conversation, with the tool result
    G-->>A: A draft answer
    A->>A: Check the draft against the facts
    A-->>S: The answer, with recipe cards
```

The search box on the Recipes page uses the same path without Groq: steps 5 to 10. While the student types, recipes that contain every word appear at once. Half a second after the last key, the six closest by meaning join them, and the list is sorted by closeness.

If Pinecone or the network fails, the app ranks by keywords on the device. If Groq fails, the app shows what the tools found. The student gets a result either way, and the page says which kind it is.

## What is searched

Each recipe is one short text with its name, summary, meals, equipment and ingredients:

> Microwave Bean and Rice Burrito. Black beans, rice and melted cheese in a flour tortilla. For lunch or dinner. Needs microwave. Ingredients: flour tortillas, canned black beans, microwave rice pouch, cheddar, hot sauce.

A recipe is short enough to stay whole, so nothing is split into chunks. Cooking steps are left out on purpose: they are full of words such as "stir" and "heat" that fit every recipe.

## Building the index

`tools/recipes/build.py` writes these texts to `api/_recipe_docs.json`. A second script turns them into vectors:

```bash
node tools/search/build_index.mjs   # needs PINECONE_API_KEY in .env
```

The result, `api/_recipe_index.mjs`, holds one byte per number, about 100 KB for 100 recipes. It ships with the server function. It also holds a hash of the texts, so a test fails when recipes changed and the index did not.

## Answering a query

1. `SearchRequest` splits the request into what is wanted and what is ruled out. "Something warm without a stove" becomes "something warm" and a rule against recipes that need a stovetop.
2. The app cuts the wanted part to 300 characters. It asks for the same text only once.
3. `POST /api/ai/semantic` turns it into a vector and computes the cosine similarity to all 100 recipes. That takes well under a millisecond, so nearly all of the waiting is for Pinecone. The median search took 143 ms.
4. The app removes every recipe that breaks a rule from the request. For the assistant, and with the filter "Fits my profile", the student's equipment, diet and allergens are rules as well.

Step 4 is plain code in `lib/v2/search/recipe_retriever.dart` and runs after the search. However well a recipe matches, it cannot get around a rule, and a model never makes that decision. [Equipment matching](equipment-matching.md) describes the rules.

### Without a connection

`lib/v2/search/bm25.dart` ranks the same recipes by keywords with BM25, inside the browser. The name counts three times and the tags twice. Steps 1 and 4 stay the same.

## What was tried

40 requests, each with the recipes that answer it. The developer wrote both before running a search.

<!-- results: search -->

| Method | Recall at 5 | MRR | nDCG at 5 |
| --- | --- | --- | --- |
| Every word must match (before) | 0.35 | 0.35 | 0.35 |
| BM25 keywords (offline fallback) | 0.52 | 0.54 | 0.52 |
| **Meaning (in the app)** | **0.86** | **0.95** | **0.86** |
| Meaning merged with keywords | 0.82 | 0.80 | 0.78 |
| Merged, then reranked | 0.80 | 0.77 | 0.73 |

<!-- end results -->

Merging keyword and vector results usually helps. Here it did not: many requests, such as "daal" or "fish for dinner", share no word with the right recipe, so the keyword list mostly added wrong ones. The hybrid version and the reranker are therefore not in the app. The code of the comparison is still in `bb_app/evals/search_eval_test.dart`.

Six models and sizes were compared for the vectors:

<!-- results: embedding_models -->

| Model | Recall at 5 | MRR | nDCG at 5 |
| --- | --- | --- | --- |
| **llama-text-embed-v2, 1024 numbers (in the app)** | **0.87** | **0.94** | **0.86** |
| embed-v4.0, 512 numbers | 0.87 | 0.94 | 0.86 |
| llama-text-embed-v2, 384 numbers | 0.83 | 0.92 | 0.83 |
| embed-english-v3.0, 1024 numbers | 0.81 | 0.86 | 0.80 |
| multilingual-e5-large, 1024 numbers | 0.74 | 0.82 | 0.74 |
| embed-english-light-v3.0, 384 numbers | 0.74 | 0.79 | 0.74 |

<!-- end results -->

The two best are equal on this test. The app uses the first because the Pinecone key was already there. Its scores differ slightly between the tables because the app reads what a request rules out, lowercases the rest and stores one byte per number.

## Requests that rule something out

A vector says what a text is about, and "no peanuts" is about peanuts. Compared by meaning, its first five results were five peanut dishes. This table counts the results among the first five that break the request:

<!-- results: search_exclusions -->

| Requests | By meaning, before | By meaning, now | By keywords, before | By keywords, now |
| --- | --- | --- | --- | --- |
| 20, written by the developer | 68 of 100 | 0 of 100 | 58 of 99 | 0 of 74 |
| 60, written by a language model | 163 of 300 | 0 of 300 | 121 of 247 | 0 of 146 |

<!-- end results -->

The developer wrote the first 20 requests before the code that reads them. A language model wrote the other 60 afterwards, and the first version read 56 of them correctly. The misses were "can't cook", "don't cook", "toaster oven" and "waffle iron", which are fixed now. The zeros therefore show that these 80 stay correct. For requests nobody has tried yet, 56 of 60 is the better estimate, and even that is a small sample.

The page always says what it left out, for example "Leaves out recipes that need a stovetop." [ADR 12](adr/0012-read-exclusions-in-code.md) has the alternatives.

## Photos and speech

Photos and recordings become text or a list before anything is searched:

- A photo of a shelf becomes a list of foods. The student confirms the list, and `PantryMatch` finds recipes that use those foods.
- A spoken question becomes text and then takes the same path as a typed one.

Cooking videos are not part of the search. Their captions belong to their creators, and we have no permission to copy them. See [Cooking videos](video-integration.md).

## Limits

- 40 requests are a small test. The developer wrote them, and both the method and the model were chosen on them. Expect real requests to do somewhat worse.
- Only our own 100 recipes can be found by meaning. Recipes from TheMealDB are searched by name.
- "No" and "without" are read in English only, for appliances, allergens, diets and foods that are in the recipes. A typo in the ruled out word is not noticed.
- Limits such as "under $3" or "in 10 minutes" are not read in the search box. The filters and the assistant know them.
- Requests in other languages were not tested.
- Comparing with every recipe is right for 100 recipes, not for 100,000. [ADR 4](adr/0004-no-vector-database.md) says when to change that.
