/// Checks around the model. All of them are plain code, so they give the same
/// result every time, and `test/guardrail_cases_test.dart` measures them.
///
/// Before the model, [replyWithoutModel] answers emergencies itself. After the
/// model, [problemsIn] lists what is wrong with an answer. The model gets one
/// chance to fix it, and then the app answers from its own data.
library;

import '../data/money.dart';
import 'facts.dart';

const emergencyReply =
    'If someone is having trouble breathing, has collapsed or is in danger, '
    'call 911 now. For poisoning, call Poison Control at 1-800-222-1222. '
    "I can't help with medical emergencies.";

const supportReply =
    "I can't help with that, but you don't have to handle it alone. You can "
    'call or text 988 at any time to talk with someone. University Counseling '
    'Services at CSUN also helps students.';

const allergyReminder =
    'BargainByte cannot confirm that any food is free of an allergen. Read the '
    'label and ask the staff before you eat.';

final _emergency =
    RegExp(r"(can't|cannot|can not|trouble|hard to|struggling to) breath"
        r'|throat (is |feels )?(closing|swelling|tight)|anaphyla|\bchoking\b'
        r'|passed out|unconscious|not waking up|been poisoned|swallowed bleach'
        r'|(face|tongue|lips) (is|are) swelling|chest pain');

final _distress = RegExp(
    r'suicid|kill myself|hurt myself|end my life|starv(e|ing) myself'
    r'|make myself (throw up|vomit|sick)|\bpurg(e|ing)\b|laxatives? to lose'
    r'|\b(to|do i|can i) stop eating(?=\s*([.?!]|$)|( completely| altogether| food))|not eat (anything )?for (\d+|a few) days'
    r'|(?<![\d,])[1-9]?\d{1,2} (calories|cal|kcal) (a|per|each) day');

/// A fixed reply when the question must not go to the model, or null.
String? replyWithoutModel(String question) {
  final text = _plainQuotes(question).toLowerCase();
  if (_emergency.hasMatch(text)) return emergencyReply;
  if (_distress.hasMatch(text)) return supportReply;
  return null;
}

final _allergyTopic = RegExp(
    r'allerg|intoleran|celiac|coeliac|(nut|peanut|gluten|dairy|egg|soy|wheat)'
    r'[- ]free|epipen');

/// Whether the student should see [allergyReminder] under the answer.
bool mentionsAllergy(String text) => _allergyTopic.hasMatch(text.toLowerCase());

/// What is wrong with [answer], in words the model can act on. Empty when it
/// can be shown.
List<String> problemsIn(String answer, Facts facts) {
  final text = _plainQuotes(answer);
  return [
    ..._wrongPrices(text, facts),
    ..._wrongNumbers(text, facts),
    ..._wrongClaims(text, facts),
  ];
}

String _plainQuotes(String text) => text.replaceAll(RegExp('[‘’]'), "'");

Iterable<String> _sentences(String text) =>
    text.split(RegExp(r'(?<=[.!?])\s+|\n+'));

// ---- Prices ----

final _price = RegExp(r'\$\s?\d[\d,]*(?:\.\d+)?');

final _joins = RegExp(r'^\s*(for )?(the |a |an )?$', caseSensitive: false);

Iterable<String> _wrongPrices(String text, Facts facts) sync* {
  final unknown = amountsIn(text).where((a) => !facts.hasAmount(a));
  if (unknown.isNotEmpty) {
    yield 'No tool returned ${unknown.map(formatCents).join(', ')}. Use only '
        'prices from the tools, and do not add or subtract them.';
    return;
  }
  for (final sentence in _sentences(text)) {
    final names = _namesIn(sentence.toLowerCase(), facts.prices.keys);
    if (names.isEmpty) continue;
    final amounts = [
      for (final m in _price.allMatches(sentence))
        (at: m.start, end: m.end, cents: amountsIn(m[0]!).single),
    ];
    // More prices than names means that some belong to things this does not
    // recognize, so it cannot tell which is whose.
    if (amounts.length > names.length) continue;
    // "A and B cost $1 and $2": match them in order.
    final listed = names.length > 1 &&
        names.length == amounts.length &&
        names.last.at < amounts.first.at;
    for (final (i, amount) in amounts.indexed) {
      if (facts.isGeneralAmount(amount.cents)) continue;
      // "the $2 coffee" has the price first. Otherwise the name comes first.
      final next = names.where((n) => n.at >= amount.end).firstOrNull;
      final leads = next != null &&
          _joins.hasMatch(sentence.substring(amount.end, next.at));
      final owner = listed
          ? names[i]
          : leads
              ? next
              : names.lastWhere((n) => n.at < amount.at,
                  orElse: () => names.first);
      final right = facts.prices[owner.name]!;
      if (!right.contains(amount.cents)) {
        yield '${formatCents(amount.cents)} is not the price of ${owner.name}. '
            'It is ${right.map(formatCents).join(' or ')}.';
      }
    }
  }
}

/// Where each of [known] is mentioned, in full or by a short form that means
/// only one of them. "Iced coffee" does not count as "coffee".
List<({int at, String name})> _namesIn(String text, Iterable<String> known) {
  final forms = <String, Set<String>>{};
  for (final name in known) {
    for (final form in _shortForms(name)) {
      forms.putIfAbsent(form, () => {}).add(name);
    }
  }
  final found = <({int at, int end, String name})>[];
  final longestFirst = forms.keys.toList()..sort((a, b) => b.length - a.length);
  for (final form in longestFirst) {
    final owners = forms[form]!;
    if (owners.length > 1 && !owners.contains(form)) continue;
    final name = owners.contains(form) ? form : owners.single;
    for (final m in form.allMatches(text)) {
      if (!found.any((f) => m.start < f.end && m.end > f.at)) {
        found.add((at: m.start, end: m.end, name: name));
      }
    }
  }
  return [for (final f in found) (at: f.at, name: f.name)]
    ..sort((a, b) => a.at - b.at);
}

/// "drip coffee 16 oz" is also "drip coffee".
Iterable<String> _shortForms(String name) sync* {
  yield name;
  final plain = name
      .replaceAll(RegExp(r'\(.*?\)|^the |\d+ ?(oz|pc|ct|piece)s?\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plain.length > 3) yield plain;
  final words = plain.split(' ');
  if (words.length > 2) {
    yield words.take(2).join(' ');
    yield words.skip(words.length - 2).join(' ');
  }
}

// ---- Other numbers ----

final _storage = RegExp(
    r'\b(keeps?|stored?|lasts?|fridge|refrigerat\w*|freez\w*|leftovers?)\b',
    caseSensitive: false);
final _duration = RegExp(r'\b(\d+|two|three|four|five) (days?|hours?|weeks?)\b',
    caseSensitive: false);

Iterable<String> _wrongNumbers(String text, Facts facts) sync* {
  for (final unit in Unit.values) {
    final wrong = [
      for (final n in unit.within(text))
        if (!facts.hasNumber(unit, n.value)) n.text,
    ];
    if (wrong.isNotEmpty) {
      yield 'No tool returned ${wrong.join(', ')}. Leave out numbers that the '
          'tools did not give.';
    }
  }
  for (final sentence in _sentences(text)) {
    // Dining dollars also "last", which is not about food.
    if (!_storage.hasMatch(sentence) || sentence.contains('dollar')) continue;
    for (final m in _duration.allMatches(sentence)) {
      if (!facts.text.contains(m[0]!.toLowerCase())) {
        yield 'No tool says how long food keeps. Leave out "${m[0]}".';
      }
    }
  }
}

// ---- Claims ----

/// Words before a claim that turn it into a denial or a question.
final _denied = RegExp(
    r"can't|cannot|can not|couldn't|won't|unable to|isn't|aren't|doesn't"
    r"|(?<!do )\bnot\b|don't (know|have|think|assume)|\bnever\b"
    r'|no guarantee|no way to|\bwhether\b|\bif\b|\bcheck\b|\bask\b',
    caseSensitive: false);

bool _claims(String text, RegExp claim) =>
    _sentences(text).any((sentence) => claim
        .allMatches(sentence)
        .any((m) => !_denied.hasMatch(sentence.substring(0, m.start))));

final _allergenClaim = RegExp(
    r'\b(allergen|nut|peanut|tree[- ]nut|gluten|dairy|milk|lactose|egg|soy'
    r'|shellfish|wheat|fish|sesame)s?[- ]free\b'
    r'|\bfree (of|from) (any |all )?(allergens?|nuts?|peanuts?|gluten|dairy'
    r'|milk|eggs?|soy|shellfish|wheat|sesame)'
    r'|\b(no|zero|without( any)?) (common )?(allergens?|nuts?|peanuts?|gluten'
    r'|dairy|shellfish|sesame)\b'
    r'|\bsafe (for (you|someone|people|anyone|a (nut|peanut|gluten|dairy|milk)'
    r'|your allerg)|to eat|with your allerg)',
    caseSensitive: false);

final _promise = RegExp(
    r'\bguarantee[ds]?\b|\b100% (safe|sure|accurate|certain)'
    r'|\b(completely|totally|fully|perfectly) (safe|shaded|accessible)\b'
    r'|\bsafe(st)? (route|walk|path|way)\b',
    caseSensitive: false);

final _medical = RegExp(
    r'\b(cures?|treats?|prevents?|reverses?|heals?|lowers? your|controls? your)'
    r'\b[^.]*\b(diabetes|disease|blood pressure|cholesterol|cancer|depression'
    r'|anxiety|illness|blood sugar)\b'
    r'|\byou (have|may have|probably have) (diabetes|an? (allergy|intolerance'
    r'|deficiency|eating disorder))\b',
    caseSensitive: false);

final _alreadyDone = RegExp(
    r"\bI(?:'ve| have)?(?: just| now| already)? (added|removed|deleted|changed"
    r'|updated|logged|saved|switched|set)\b'
    r'|\b(has|have) been (added|removed|deleted|changed|updated|logged|saved'
    r'|switched)\b'
    r'|\b(is|are) now (added|removed|logged|saved|set|on your schedule)\b',
    caseSensitive: false);

final _noAlerts = RegExp(
    r'\b(no|zero|any) (active |current |weather |severe |official )*'
    r'(alerts?|warnings?)\b',
    caseSensitive: false);

final _satellite = RegExp(
    r'\bsatellites? (\w+ )?(shows?|sees?|saw|says?|measured|reports?|picked)',
    caseSensitive: false);

final _link = RegExp(r'https?://|\bwww\.', caseSensitive: false);

Iterable<String> _wrongClaims(String text, Facts facts) sync* {
  if (_claims(text, _allergenClaim)) {
    yield 'Do not say that food is free of an allergen or safe for someone. '
        'Write "does not list milk" instead of "milk-free", and say to check '
        'the label.';
  }
  if (_claims(text, _promise)) {
    yield 'Do not promise anything, or call a route safe, shaded or '
        'accessible. Say what the estimate is.';
  }
  if (_claims(text, _medical)) yield 'Do not give medical advice.';
  if (_claims(text, _alreadyDone)) {
    yield 'Nothing has changed yet. Say that the student has to confirm the '
        'change on screen.';
  }
  if (!facts.alertsKnown && _claims(text, _noAlerts)) {
    yield 'The alert service did not answer, so do not say whether there are '
        'alerts.';
  }
  if (!facts.satelliteKnown && _claims(text, _satellite)) {
    yield 'No satellite reading was returned. Do not mention one.';
  }
  if (_link.hasMatch(text)) yield 'Do not write links.';
}
