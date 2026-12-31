# Cooking videos

36 of the 100 recipes link to a YouTube video of a similar dish. This page explains how the videos were chosen, how they play, and why their contents are not part of the search.

## Choosing a video

A video has to show the same kind of dish made with the same appliance, as its title says. A microwave recipe never links to a stovetop tutorial. When nothing suitable was found, the recipe has no video.

The videos were chosen by title and thumbnail. Nobody watched each one from start to end, so the page says that amounts can differ and that the written steps count.

`tools/recipes/videos.json` stores the address, creator and title of each. Two checks protect the list:

- `python tools/recipes/check_videos.py` asks YouTube whether each video still exists and may be embedded. Run it before a release. On December 29, 2026, all 36 passed.
- A test makes sure that no two recipes share a video.

## Playing a video

1. The page first shows only a still picture. YouTube's player is not loaded.
2. When the student presses play, the app opens YouTube's own player from `youtube-nocookie.com`. It brings captions, speed, picture-in-picture and full screen.
3. A link opens the same video on YouTube.

The Watch tab lists all recipes with a video, with filters for kitchen, profile and saved ones.

## Cooking along

The cooking mode shows one large step at a time, next to the video on wide screens and below it on phones.

| Feature | How it works |
|---|---|
| Steps | Buttons, arrow keys, swiping, or voice |
| Ingredients | A checklist before the first step |
| Timers | Several at once. Each counts to a moment on the clock, so a hidden tab does not slow it down, and the alarm is planned on the browser's audio clock |
| Hands-free | Reads each step aloud and listens for "next", "back", "repeat", "start timer" and "stop timer". The microphone is asked for only then |
| Screen | Stays on while cooking, where the browser allows it |
| Text size | Changed on the page |

Voice commands use the browser's own speech recognition. In Chrome and Safari, the browser may send the sound to its maker for that. BargainByte does not receive or store it. The panel that turns hands-free on says so.

## Not in the search

The assistant answers from recipes, not from videos. Captions and speech belong to the creators of the videos, YouTube's terms do not allow downloading them, and we have no permission. So BargainByte does not copy, transcribe or search them, and shows no chapters or timestamps. The app never invents one.

If a creator agreed, their transcript would become one more kind of document next to the recipes, with the name of the video and the time of each part. [Recipe search](rag-pipeline.md) would find it the same way.
