# Privacy

BargainByte has no login, no advertising and no tracking. What a student enters stays in the browser, with two exceptions: classes are copied to a database, and some features send text, sound or a picture to a service that reads it. This page lists all of it.

## What stays in the browser

Settings, class schedule, meal log, receipts, pantry, grocery list, saved recipes and feedback on suggestions. They are in the browser's storage under one key, and the [data dictionary](data-dictionary.md#saved-on-the-device) lists every field.

Anyone who can use the same browser profile can see them. On a shared computer, choose **Delete my data** before leaving.

## What the BargainByte server keeps

Only classes: course number and title, days and times, building, room and semester dates. They are stored under a random ID that Supabase creates when the first class is saved. There is no name and no email address. Database rules let each ID reach only its own rows: see [Database](database-schema.md#who-may-do-what).

A schedule can still point to a person, because few students share one. Treat it as personal data.

## What is sent to other services

| When you | This is sent | To |
|---|---|---|
| Ask the assistant | The question, earlier questions in the chat, and what the app looks up, such as your schedule, budget or pantry | Groq |
| Ask by voice | The recording, 30 seconds at most | Groq |
| Ask for advice about your week | The meals, prices and times of the plan | Groq |
| Import a schedule or pantry from a photo | The photo | Groq |
| Search recipes by meaning | The search text | Pinecone |
| Scan a receipt | The photo | OCR.space |
| | The lines read from it | Cohere |
| Look up a barcode | The number | Open Food Facts |
| Use voice commands while cooking | Sound, while the microphone is on | The maker of your browser |

Requests to Groq, Pinecone, OCR.space and Cohere go through the BargainByte server, so these services do not see your network address. The server passes the content on and keeps none of it. Your name is never part of a request, and a test holds that.

Each service has its own rules for what it keeps. BargainByte uses their free plans, which can have weaker terms than paid ones. Before opening the app to many students, read those terms again.

### Photos

Phones write the place, the time and the camera into a photo. Before a photo is sent:

1. The browser draws it again at 1,600 pixels or less. The new file has none of these details.
2. Detail blocks that are still in a JPEG are cut out.
3. A format that the browser cannot open is refused, because it could not be cleaned.

`test/photo_test.dart` and `e2e/photos.spec.mjs` check this with a photo that contains a place.

### Location

The browser asks for your location only after you choose **Start routes from my location** on the map. The app uses it on the device to find a route, and does not save or send it. A location away from campus is ignored.

## What other websites can see

Some data comes straight from its source. Like any website, that source sees your network address:

- Weather and air: Open-Meteo and the National Weather Service
- Satellite images: NASA. Satellite orbits: CelesTrak
- Map images: OpenStreetMap, and the U.S. Geological Survey for the aerial photo
- Photos and videos: Unsplash and YouTube. YouTube's player loads only after you press play, from its address without cookies
- Recipes from other cooks: TheMealDB

Fonts and the drawing engine come from BargainByte's own site, so opening a page does not contact Google. The exception is a character that our fonts lack, such as an emoji or a Chinese character. The browser then downloads a font for it from Google.

## Your controls

All of these are on the Profile page under **Your data**:

- **Download my data** saves everything on the device as one JSON file.
- **Keep meals and receipts** sets how long they stay: until you delete them, one year or 90 days.
- **Reset my suggestions** forgets what your feedback taught the ranking.
- **Delete my data** empties the browser's storage and deletes the anonymous account with its classes. If the server cannot be reached, the app tries again the next time it opens.

## Suggestions and models

Feedback on suggestions changes six numbers on the device. No model is trained on student data. The ranking model learned from invented students: see the [dataset card](dataset-card.md).

## What the server writes down

The logs say which service was called, how it answered and how long it took. They contain no text from students and no addresses: see [Observability](observability.md). To count requests, the server holds network addresses in memory for up to one minute. The hosting company keeps its own access logs.

## Limits

- Clearing the browser's storage by hand removes the ID that belongs to saved classes. They then stay in the database with no owner, because there is no automatic cleanup. **Delete my data** avoids this.
- Voice commands while cooking use speech recognition from the browser. In Chrome, it sends the sound to Google.
- This page describes a student project. It has not been reviewed by a lawyer or by CSUN.
