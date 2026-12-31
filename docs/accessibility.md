# Accessibility

BargainByte aims for [WCAG 2.2](https://www.w3.org/TR/WCAG22/), level AA. This page lists what is in place, how it was tested, and which problems remain.

> **Not a claim of compliance.** Automatic checks find only part of all problems. Nobody has tested the app with a screen reader in daily use, and no person with a disability has reviewed it yet.

## What is in place

| If you | The app |
|---|---|
| Use a screen reader | Names every control and picture, has one main heading on each page, and reads cards as one item. A page that opens is read from its title. New results and answers are announced |
| Use only a keyboard | Reaches everything with Tab. The first stop skips the menu. A ring shows where you are. Esc closes a panel and returns to the button that opened it. Ctrl+K or Cmd+K opens a question |
| Need larger text | Offers up to 200% on the Profile page, and its own button while cooking. Text wraps and is not cut off |
| Have low vision or see colors differently | Has a light and a dark theme with enough contrast. States such as open, closed, good or poor are always written, never shown by color alone |
| Have trouble with small targets | Makes every button at least 44 by 44 pixels |
| Are disturbed by motion | Turns animations off when your device asks for less motion |
| Do not hear, or cannot play sound | Never needs sound. A recipe is complete in writing, and a finished timer also shows a message. Captions on videos depend on their makers |
| Cannot touch the screen while cooking | Reads steps aloud and listens to a few words, in browsers that support it |
| Are new to cooking | Shows one step at a time, lists what you need first, and explains when food is done. Actions can be undone, or ask first |

## How it was tested

| Check | Covers | Runs |
|---|---|---|
| [axe](https://github.com/dequelabs/axe-core) in Chrome and WebKit, `e2e/pages.spec.mjs` | 18 addresses, on a phone and a desktop size | In CI |
| axe on open panels, `e2e/keyboard.spec.mjs` | 8 panels: name, focus inside, Esc, focus returns | In CI |
| Contrast, `accessibility_test.dart` | Text and icons on every page, on a phone and a desktop size, and on every panel, in both themes | In CI |
| Target size | Every control on every page and panel, 44 by 44 pixels | In CI |
| Large text | Every page at 200% on a phone 390 pixels wide, and every panel at 320 pixels. No word is cut | In CI |
| Reading order and headings | One main heading, no button inside a button, on every page | In CI |
| Keyboard | Menu, skip link, focus ring, panels, question shortcut | In CI |
| Reading order by eye | Every page, listed as a screen reader would read it | By hand |

axe finds two problems, both caused by Flutter, and the tests leave them out:

- `meta-viewport`: pinch zoom is off. Use the text size on the Profile page, or the browser's zoom on a computer.
- `region`: the backdrop behind an open panel is outside the landmarks. It has no content.

## Known problems

- **Pinch zoom does not work**, because Flutter draws the page itself.
- **Links to other websites are announced as buttons.** Their names say that they open in a new tab.
- **Long pages are built while scrolling.** A screen reader's list of headings is complete only after the page was scrolled once.
- **The page jumps when a screen reader moves to something outside the window.** Flutter 3.29 moves by most of a window at a time instead of exactly to that place.
- **Some hints are Flutter's own**, such as "double tap to expand" on a computer.
- **Short messages at the bottom of the window** are announced, but are not inside a landmark.
- **The course of a walking route is only drawn on the map.** The text gives its time, distance, shade and stairs, but no directions from turn to turn. Everything else on the map is also in the list of places.
- **Voice commands** work only in browsers with speech recognition, in English.
- The app is in English only.

## For developers

Flutter builds a hidden copy of each page for screen readers. In version 3.29 it calls every page a dialog and every active filter "selected". `bb_app/web/accessibility.js` corrects these roles and moves the reading position: to the title of what just opened, and back to the button when a panel closes. After a Flutter upgrade, try the app without each part of that file, because newer versions may not need it.

When you add something:

- Use `Heading` for titles, `showPanel` for panels and `ReadTogether` for cards. They carry the right roles.
- Write what a picture shows in its label. Leave decoration without one.
- Do not say "click here" or refer to a color or a position. The [style guide](content-style-guide.md#words-for-accessibility) has examples.
- Run `flutter test test/accessibility_test.dart`. New pages are included automatically, and a new panel has to be added to its list.

## Report a problem

Open an [issue on GitHub](https://github.com/haroldflint63/BargainBite-v2/issues) and say which device, browser and assistive technology you use.
