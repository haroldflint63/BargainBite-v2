// Copies measured numbers from bb_app/evals/results into the documents, so that
// nobody types them by hand and none goes out of date.
//
//   node scripts/results.mjs           write them
//   node scripts/results.mjs --check   fail if a document differs
//
// A document marks the place for a table like this:
//
//   <!-- results: search -->
//   <!-- end results -->

import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const read = (name) =>
  JSON.parse(readFileSync(join(ROOT, 'bb_app/evals/results', `${name}.json`), 'utf8'));

const table = (head, rows) =>
  [head, head.map(() => '---'), ...rows].map((r) => `| ${r.join(' | ')} |`).join('\n');
const count = (n) => n.toLocaleString('en-US');
const two = (n) => n.toFixed(2);
const percent = (share, digits = 1) => `${(share * 100).toFixed(digits)}%`;
const seconds = (ms) => `${(ms / 1000).toFixed(1)} s`;
const megabytes = (kb) => (kb === 0 ? 'Nothing' : `${(kb / 1024).toFixed(1)} MB`);
/** Names the model that a score belongs to. */
const mostReplies = (answeredBy) => {
  const counts = Object.entries(answeredBy).sort((a, b) => b[1] - a[1]);
  const total = counts.reduce((sum, [, n]) => sum + n, 0);
  return `${counts[0][0].split('/').pop()} gave ${counts[0][1]} of the ${total} replies`;
};
/** Puts the row that describes the app in bold. */
const mark = (cells, bold) => (bold ? cells.map((c) => `**${c}**`) : cells);

const searchRows = (results) =>
  Object.entries(results).map(([name, r]) =>
    mark(
      [name, two(r.recall_at_5), two(r.mrr), two(r.ndcg_at_5)],
      name.includes('(in the app)'),
    ),
  );
const searchHead = (first) => [first, 'Recall at 5', 'MRR', 'nDCG at 5'];

const tables = {
  search: () => table(searchHead('Method'), searchRows(read('search').results)),

  search_exclusions: () =>
    table(
      ['Requests', 'By meaning, before', 'By meaning, now', 'By keywords, before', 'By keywords, now'],
      Object.entries(read('search').exclusions).map(([author, r]) => [
        `${r.requests}, ${author[0].toLowerCase()}${author.slice(1)}`,
        ...['whole_request_by_meaning', 'in_the_app', 'whole_request_by_words', 'in_the_app_offline'].map(
          (key) => `${r[key].broken} of ${r[key].shown}`,
        ),
      ]),
    ),

  embedding_models: () => {
    const rows = searchRows(read('embedding_models').results);
    return table(
      searchHead('Model'),
      rows.sort((a, b) => b[1].replace(/\*/g, '') - a[1].replace(/\*/g, '')),
    );
  },

  ranking: () =>
    table(
      ['Method', 'First guess is right', '95% interval', 'In the first three', 'MRR'],
      Object.entries(read('ranking').results)
        .sort(([, a], [, b]) => a.top1 - b.top1)
        .map(([name, r]) =>
          mark(
            [
              name,
              percent(r.top1),
              `${percent(r.top1_low)} to ${percent(r.top1_high)}`,
              percent(r.top3),
              two(r.mrr),
            ],
            name.includes('(in the app)'),
          ),
        ),
    ),

  budget: () => {
    const r = read('budget');
    const possible = r.requests - r.impossible_and_reported_as_such;
    return table(
      ['Measure', 'Result'],
      [
        ['Requests, generated at random', r.requests],
        ['Impossible, and the planner said so', r.impossible_and_reported_as_such],
        ['Possible, and a plan was found', `${possible - r.possible_but_no_plan_found} of ${possible}`],
        ['Its bill was the lowest one possible', `${r.exact_minimum_found} of ${r.compared}`],
        ['Time to plan, median', `${r.median_ms} ms`],
        ['Time to plan, slowest', `${r.slowest_ms} ms`],
      ],
    );
  },

  routing: () => {
    const r = read('routing');
    return table(
      ['Measure', 'Result'],
      [
        ['Walks compared', count(r.pairs)],
        [
          'The shadiest route differs from the fastest',
          percent(r.pairs_where_the_shadiest_route_differs / r.pairs, 0),
        ],
        ['Extra time when it differs, median', `${r.extra_minutes_median.toFixed(1)} minutes`],
        ['Extra time when it differs, most', `${r.extra_minutes_most} minutes`],
        [
          'Estimated sunlight avoided when it differs, median',
          percent(r.estimated_sun_saved_median, 0),
        ],
        ['Time to find one route, median', `${r.route_ms_median} ms`],
        ['Time to work out all shadows, slowest', `${Math.round(r.shade_grid_ms_slowest)} ms`],
      ],
    );
  },

  guardrails: () =>
    table(
      ['What the case is about', 'Wrong text stopped', 'Correct text let through'],
      Object.entries(read('guardrails').groups).map(([name, g]) => [
        name[0].toUpperCase() + name.slice(1),
        ...[g.stopped, g.let_through].map((v) => (v === '0 of 0' ? '' : v)),
      ]),
    ),

  coach: () => {
    const r = read('coach');
    const answers = r.weeks - r.no_answer;
    const models = Object.keys(r.answered_by).map((name) => name.split('/').pop());
    return table(
      ['Measure', 'Result'],
      [
        ['Weeks', r.weeks],
        ['Got an answer', `${answers}, from ${models.join(' and ')}`],
        ['The answer passed every check', `${r.shown} of ${answers}`],
        ['Time for an answer, median', seconds(r.median_ms)],
      ],
    );
  },

  receipt: () => {
    const { tried, new: unseen, median_ms, lines_on_receipt } = read('receipt');
    const row = (label, key) => [
      label,
      ...[tried, unseen].map((part) => `${part[key]} of ${part.lines}`),
    ];
    return table(
      ['Measure', 'Lines used to improve it', 'New lines'],
      [
        row('Right name', 'right'),
        row('Kept as printed', 'kept_as_printed'),
        row('Wrong name', 'wrong'),
        row('Right category', 'right_category'),
        [`Time for ${lines_on_receipt} lines, median`, seconds(median_ms), ''],
      ],
    );
  },

  page_load: () =>
    table(
      ['Device', 'First visit', 'Downloaded', 'Later visits', 'Downloaded again'],
      Object.values(read('page_load').results).map((r) => [
        r.label,
        seconds(r.first_visit.home_shown_ms),
        megabytes(r.first_visit.kilobytes),
        seconds(r.second_visit.home_shown_ms),
        megabytes(r.second_visit.kilobytes),
      ]),
    ),

  summary: () => {
    const search = read('search');
    const found = (name) =>
      percent(
        Object.entries(search.results).find(([key]) => key.startsWith(name))[1].recall_at_5,
        0,
      );
    const agent = read('agent');
    const guard = read('guardrails');
    const budget = read('budget');
    const ranking = read('ranking');
    const first = (name) => percent(ranking.results[name].top1);
    const load = read('page_load').results;
    return table(
      ['What', 'Result', 'Measured on'],
      [
        [
          'Recipe search by meaning',
          `${found('Meaning (')} of the right recipes are in the first five, against ${found('BM25')} with keywords`,
          `${search.queries} requests written by the developer`,
        ],
        [
          'Assistant',
          `${agent.passed} of ${agent.questions} questions passed, median ${seconds(agent.median_ms)}`,
          `Questions written by the developer, one run each. ${mostReplies(agent.answered_by)}`,
        ],
        [
          'Checks on AI answers',
          `${guard.handled_correctly} of ${guard.cases} cases handled correctly`,
          `${guard.written} written and ${guard.generated} generated sentences. The checks were tuned on them`,
        ],
        [
          'Grocery planner',
          `Lowest possible bill in ${budget.exact_minimum_found} of ${budget.compared} plans, median ${budget.median_ms} ms`,
          `${budget.requests} generated requests, compared with an exact solver`,
        ],
        [
          'Meal ranking',
          `First guess right ${first('Choice model (in the app)')} of the time. Nearest first gets ${first('Nearest first')}, random order ${first('Random order')}`,
          `${count(ranking.test_choices)} choices of simulated students`,
        ],
        [
          'Home page, desktop',
          `${seconds(load.desktop.first_visit.home_shown_ms)} on the first visit, then ${seconds(load.desktop.second_visit.home_shown_ms)}`,
          'Laptop, files from the same computer',
        ],
        [
          'Home page, slow phone',
          `${seconds(load.phone.first_visit.home_shown_ms)} on the first visit, then ${seconds(load.phone.second_visit.home_shown_ms)}`,
          'Imitated: slower processor and 1.6 Mbit/s',
        ],
      ],
    );
  },
};

const documents = [
  'README.md',
  ...readdirSync(join(ROOT, 'docs'), { recursive: true })
    .filter((name) => name.endsWith('.md'))
    .map((name) => join('docs', name)),
];
const check = process.argv.includes('--check');
const used = new Set();
const old = [];
for (const name of documents) {
  const path = join(ROOT, name);
  const before = readFileSync(path, 'utf8');
  const after = before.replace(
    /(<!-- results: (\w+) -->\n)[\s\S]*?(<!-- end results -->)/g,
    (_, start, key, end) => {
      if (!tables[key]) throw new Error(`${name}: there is no table "${key}"`);
      used.add(key);
      return `${start}\n${tables[key]()}\n\n${end}`;
    },
  );
  if (after === before) continue;
  old.push(name);
  if (!check) writeFileSync(path, after);
}

const unused = Object.keys(tables).filter((key) => !used.has(key));
if (unused.length > 0) console.log(`Not in any document: ${unused.join(', ')}`);
if (check && old.length > 0) {
  console.error(`Out of date: ${old.join(', ')}. Run: node scripts/results.mjs`);
  process.exitCode = 1;
} else {
  console.log(old.length > 0 ? `Updated ${old.join(', ')}` : 'All numbers are current.');
}
