// Flutter 3.29 builds a hidden page for screen readers. This corrects what it
// cannot say yet. Try the app without each part after a Flutter upgrade.
const name = 'flt-semantics-identifier';

const pages = `[${name}="page"]`;
const panels = '[role="dialog"]';

/** Pages and panels where the reading position has been. */
const opened = new WeakSet();

/**
 * The id of what had the focus last in each of them. Flutter removes a page
 * while a panel is in front of it, and then builds it again with the same ids.
 */
const lastFocused = new Map();
addEventListener('focusin', ({ target }) => {
  const place = target.closest(`${pages}, ${panels}`);
  if (opened.has(place)) lastFocused.set(place.id, target.id);
});

/** Where the reading position was put, while the page may still be loading. */
let start;
const loadingTime = 5000;

/**
 * Moves the reading position to the title of a page or panel that just opened.
 * Flutter picks the first part it finds: an unnamed scroll area, the Back
 * button, or nothing while a panel is still sliding in.
 *
 * A page that returns goes on where it was, for example at the button that
 * opened the panel. Flutter does that too, but not on an iPhone:
 * https://github.com/flutter/flutter/issues/150030
 */
function startReading(place) {
  if (opened.has(place)) return;
  const before = document.getElementById(lastFocused.get(place.id));
  const part = place.contains(before) ? before : place.querySelector('h1, h2');
  if (!part) return;
  opened.add(place);
  const focused = document.activeElement;
  const chosenByFlutter =
    focused === part || focused.role === 'group' || focused.textContent === 'Back';
  if (place.contains(focused) && !chosenByFlutter) return;
  if (part.matches('h1, h2')) part.tabIndex = -1;
  part.focus({ preventScroll: true });
  start = { part, until: performance.now() + loadingTime };
}

/** Flutter moves this part when its page grows. That takes the focus off it. */
function returnToStart() {
  if (!start || performance.now() > start.until) return;
  if (document.activeElement === document.body) start.part.focus({ preventScroll: true });
}

// From here on, the visitor decides.
for (const action of ['keydown', 'pointerdown']) {
  addEventListener(action, () => (start = undefined), true);
}

function correct() {
  // Page and navigation landmarks. Flutter calls every route a dialog.
  for (const page of document.querySelectorAll(`${pages}:not([role="main"])`)) {
    page.setAttribute('role', 'main');
  }
  for (const bar of document.querySelectorAll(`[${name}="navigation"]:not([role="navigation"])`)) {
    bar.setAttribute('role', 'navigation');
  }

  // Only tabs and options can be "selected". A link to the open page is
  // "current", and a filter that is on is "pressed".
  for (const button of document.querySelectorAll('[role="button"][aria-selected]')) {
    const selected = button.getAttribute('aria-selected');
    button.removeAttribute('aria-selected');
    if (!button.closest('[role="navigation"]')) {
      button.setAttribute('aria-pressed', selected);
    } else if (selected === 'true') {
      button.setAttribute('aria-current', 'page');
    } else {
      button.removeAttribute('aria-current');
    }
  }

  // A dialog is named by its heading, or by its first text.
  for (const dialog of document.querySelectorAll(`${panels}:not([aria-labelledby])`)) {
    const heading = dialog.querySelector('h1, h2, h3');
    if (heading) {
      dialog.setAttribute('aria-labelledby', heading.id);
    } else if (!dialog.getAttribute('aria-label')) {
      const text = dialog.querySelector('span')?.textContent;
      if (text) dialog.setAttribute('aria-label', text);
    }
  }

  document.querySelectorAll(`${pages}, ${panels}`).forEach(startReading);
  returnToStart();
}

new MutationObserver(correct).observe(document.documentElement, {
  subtree: true,
  childList: true,
  attributeFilter: ['aria-selected', 'role', name],
});
