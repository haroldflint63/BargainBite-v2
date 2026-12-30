// Flutter 3.29 builds a hidden page for screen readers. This corrects what it
// cannot say yet. Try the app without each part after a Flutter upgrade.
const name = 'flt-semantics-identifier';

const pages = `[${name}="page"]`;
const panels = '[role="dialog"]';

/** Pages and panels whose title had the reading position once. */
const opened = new WeakSet();

/**
 * Moves the reading position to the title of a page or panel that just opened.
 * Flutter picks the first part it finds: an unnamed scroll area, the Back
 * button, or nothing while a panel is still sliding in.
 */
function startAtTitle(place) {
  const title = place.querySelector('h1, h2');
  if (!title || opened.has(place)) return;
  opened.add(place);
  const focused = document.activeElement;
  const chosenByFlutter = focused.role === 'group' || focused.textContent === 'Back';
  if (place.contains(focused) && !chosenByFlutter) return;
  title.tabIndex = -1;
  title.focus({ preventScroll: true });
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

  document.querySelectorAll(`${pages}, ${panels}`).forEach(startAtTitle);
}

new MutationObserver(correct).observe(document.documentElement, {
  subtree: true,
  childList: true,
  attributeFilter: ['aria-selected', 'role', name],
});
