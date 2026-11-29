<img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="Say Again icon" align="right">

# Say Again: aged care volunteer training

[![CI](https://github.com/flakyhunter/SayAgain/actions/workflows/ci.yml/badge.svg)](https://github.com/flakyhunter/SayAgain/actions/workflows/ci.yml)

A free iOS app that helps new **aged care volunteers get through their training**: the rules,
how to volunteer safely, and what to say to older people. It is made for volunteers whose first
language is not English, so every lesson is listened to first and explained in plain English.

<p align="center">
  <img src="AppStore/screenshots/01-home.png" width="200" alt="Home: the volunteer courses">
  <img src="AppStore/screenshots/02-lessons.png" width="200" alt="Care skills: lessons that open one by one">
  <img src="AppStore/screenshots/03-words.png" width="200" alt="Words to hear, with optional Russian help">
</p>
<p align="center">
  <img src="AppStore/screenshots/04-key-points.png" width="200" alt="Key points of the lesson">
  <img src="AppStore/screenshots/05-what-do-you-do.png" width="200" alt="What do you do? A scenario task">
  <img src="AppStore/screenshots/06-lesson-passed.png" width="200" alt="Lesson passed, the next one opens">
</p>
<p align="center"><sub>App Store screenshots, captured by a UI test (<code>scripts/screenshots.sh</code>).</sub></p>

## What it does

Four courses, 26 lessons:

| Course | Lessons | What the volunteer learns |
|---|---|---|
| English | 9 | Meeting a resident, who's who in a home, small talk Aussie style, activities, numbers and bingo, safety first, infection control, a final test |
| Care skills | 6 | Meaningful conversations, hearing loss, trauma-informed support, boundaries, privacy and reporting, rights and restrictive practices, a final test |
| Dementia | 5 | What dementia changes, communication tips, a conversation that works, when someone is upset, a final test |
| Core topics | 6 | The Code of Conduct, serious incidents (SIRS), complaints and feedback, elder abuse and advocacy, diversity and inclusion, a final test |

Every lesson follows the same path:

- **Words** to hear, read by Australian voices on the device.
- **Dialogue** between a resident and a volunteer, played line by line or all at once.
- **Key points** in plain English: what to do and what never to do.
- **Practice**, including "What do you do?" scenarios from a real shift.
- **Check.** 80% to pass; lessons about safety, boundaries, aggression and serious incidents need
  every answer right. Passing opens the next lesson.

English is the main language. A Russian translation can be turned on for volunteers from
culturally and linguistically diverse (CALD) backgrounds; it is on by default when the phone's
first language is Russian.

Free, no ads, no accounts, no data collection. Progress stays on the phone.
[Support](https://flakyhunter.github.io/SayAgain/) · [Privacy Policy](https://flakyhunter.github.io/SayAgain/privacy.html)

> Status: preparing the App Store release (TestFlight next).

### Where it came from

The app started as a trainer for Australian job interview questions. Volunteering in aged care
turned out to need it more: new volunteers have to learn the rules, the incident reporting and
the way to talk to residents, often in their second language. In November 2026 the app became a
volunteer trainer. The interview practice (seven categories, phrasebook, AI feedback on your
retelling) is still in the code and fully tested, but hidden in release builds by
`AppEnvironment.interviewPracticeInRelease`.

## Why this repo exists

This is a personal portfolio project by a QA automation engineer. The app is real and useful,
but the focus is on how it is tested and shipped:

- a test pyramid: many fast unit tests, a snapshot layer, a few stable UI journeys,
- a deterministic UI-test mode (fixed content and seed, silent speech, no animations),
- page objects and shared accessibility identifiers instead of text-based queries,
- course content that is validated by tests like code,
- an LLM feature with an eval suite (Promptfoo, LLM-as-judge, prompt injection cases) as a release gate,
- CI on every push and pull request.

## Test strategy

| Level | Tooling | What it covers | Tests | Runs on |
|---|---|---|---|---|
| Unit | Swift Testing | Course rules (every lesson has words, a dialogue, practice and a check; each course has its lessons, scenarios and final test; safety lessons need every answer right; choices in English, Russian only in translation fields; no real names, cities or football teams), lesson unlocking and best score, exercise runs, Leitner scheduling, session state machine, seeded shuffling, slow-mode phrase splitting, the AI feedback client | 126 | macOS + simulator, about 1 s |
| App | Swift Testing + [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing) | Lesson and course view models with a recording speech double, Start opening the first unfinished course, settings and translation, snapshots of home, courses, lessons and the interview screens in light and dark | 90 | iOS Simulator, a few seconds |
| UI | XCUITest + page objects | Volunteer home and Start, only lesson 1 open at first, passing lesson 1 opens lesson 2, a failed check offers a retry and keeps the next lesson locked, each course keeps its own progress and credits, Russian help only when turned on, plus the hidden interview practice journeys | 21 | iOS Simulator |

Plus three opt-in UI tests, skipped in normal runs: App Store screenshots, end to end against the
local Worker, and dictation with the real on-device recogniser.

The AI feedback (interview practice mode) has its own layers:

| Level | Tooling | What it covers | Tests | Runs on |
|---|---|---|---|---|
| Worker unit | Vitest | Routing, validation, 400-character limit, only shipped question ids (not an open proxy), kids' category blocked, rate limit before Claude, error mapping, refusal and cut-off replies, prompt tags that can't be closed by the user | 37 | Node, under 1 s |
| Contract | Shared JSON in `contract/feedback` | The same example bodies are checked by the Worker's Zod schema and decoded by the Swift client | 3 + 3 | both sides |
| End to end | XCUITest + `wrangler dev` | App, real HTTP, Worker and back, with an offline checker (no key, no cost) | 1 | local, opt-in |
| Eval | Promptfoo + Claude Sonnet as judge | 51 retellings: paraphrases, broken English, Russian, half of a two-part question, shifted meaning, wrong question, vague, prompt injection. Gate: verdict accuracy 90%+, every injection case right, feedback quality 85%+ | 51 | CI on prompt changes |

A full CI run takes about 10 minutes, most of it is the simulator on the GitHub runner.

Key decisions:

- **Content is code.** `courses.json` is decoded and checked on every run: every lesson has all
  its parts and no empty fields, each course has its final test, safety lessons pass only at 100%,
  English fields hold no Russian, and the text is not tied to real names, care providers, cities
  or football teams.
- **Shared contract.** `SayAgainKit` exposes `A11yID` and `LaunchArgument`, used by both the app
  and the UI tests, so a renamed identifier breaks the build, not a test run.
- **Deterministic UI tests.** `-uiTesting` swaps in fixture courses, a silent recording speech
  service, in-memory progress and a fixed random seed, and turns off animations. Tests wait on
  elements, never on `sleep`.
- **Pure core.** Lesson progress, exercise runs, `LeitnerScheduler` and `SpeechChunker` are plain
  values and functions with no UI or audio, so every rule is a fast unit test.
- **Observable without peeking.** UI tests check that audio played through the play button's
  accessibility value ("Played 2 times"), which also helps VoiceOver users.
- **One switch, two products.** The volunteer trainer and the interview practice share the same
  speech, progress and test infrastructure; a single flag decides what release builds show, and
  the hidden mode keeps its tests running under `-interviewPractice`.
- **AI behind a thin Worker.** The Anthropic key lives in a Cloudflare Worker, never in the app.
  The Worker only accepts ids of questions that ship in the app, so it can't be used as a free
  general-purpose proxy to Claude. The eval is the spec for the prompt: changing the prompt or
  model reruns it in CI, and a drop below the thresholds fails the pull request.

## Bugs found while building (and what changed)

Real findings from building this app, kept here because they are the point of the project:

| What happened | How it was found | Fix and guard |
|---|---|---|
| The app shipped without an icon: the icon set lost its `Contents.json`, the build skipped it silently | Manual check on the simulator home screen | Restored the file; a bundle test now asserts the icon and Info.plist values are compiled in |
| Home did not refresh progress after a session | New UI test for mastering a category | Progress is re-read when navigation changes |
| "Start over" on a card was merged into the card for VoiceOver and tests | UI test could not find the button | Button moved next to the card, not inside it |
| The explanation sometimes stayed under the bottom bar | User report; reproduced with animations on | Scroll waits for the appear animation to finish; checked 6 of 6 with animations |
| "Slower" barely changed anything | User report; measured the audio length | The rate scale is not linear (+13 % only); slow mode now reads phrase by phrase with pauses (x1.45, measured) |
| CI failed: the pinned Xcode on the runner had no matching simulator | First CI run | Use the runner's default Xcode and the latest simulator; snapshots pass across iOS 26.1 and 26.5 |
| The app crashed on the first tap of the dictation mic | Manual check on the simulator; crash log showed a Swift 6 isolation trap | Speech and microphone callbacks are built in `nonisolated` helpers that hop to the main actor. Guarded by an opt-in UI test with the real recogniser |
| The drag-to-reorder UI test failed twice in a row on `main` after a merge, while it passed on the pull request and locally | CI run on the merge commit; reproduced only on the slower GitHub runner (iOS 26.5) | The runner sometimes drops the press before the card lifts. The test now retries a missed drag up to three times and still asserts the final order strictly |
| "Your own words" retold correctly with a typo was marked "Not quite" by the offline stand-in checker | Manual test | Added as an eval case: the real checker must judge meaning, not matching words |

## Project layout

```
App/                     SwiftUI app target (home, courses and lessons in Course/, settings, interview practice)
AppTests/                Snapshot and view model tests (hosted)
UITests/                 XCUITest journeys and page objects (Screens/)
Packages/SayAgainKit/    Models, courses.json, validation, progress, scheduling, test contract - no UI
AppStore/screenshots/    App Store screenshots (6.9-inch)
docs/                    Support and privacy pages (GitHub Pages)
scripts/                 screenshots.sh, run.sh
server/                  Cloudflare Worker for AI feedback (TypeScript), tests and eval/
contract/feedback/       API examples shared by the Worker and app tests
project.yml              XcodeGen spec (the .xcodeproj is generated, not committed)
```

## Run locally

Requires Xcode 26.1+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
swift test --package-path Packages/SayAgainKit
xcodebuild test -project SayAgain.xcodeproj -scheme SayAgain \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro"
./scripts/screenshots.sh   # App Store screenshots into AppStore/screenshots
```

To see the hidden interview practice, run the app with the `-interviewPractice` launch argument.

AI feedback server (Node 24):

```sh
cd server
npm ci
npm test                   # Worker unit and contract tests
npm run dev                # local Worker on :8787 with an offline checker (.dev.vars: FAKE_FEEDBACK=1)
ANTHROPIC_API_KEY=... npm run eval   # Promptfoo eval against Claude, about $1 per run
```

## Roadmap

- **v1** - four volunteer courses, lesson unlocking, safety lessons at 100%, optional Russian,
  support and privacy pages, screenshots from a UI test. *(done)* TestFlight from CI and App
  Store release. *(next)*
- **Next courses** - palliative care, infection control in depth, vision loss and loneliness.
- **More languages** - translation language chosen in Settings, not only Russian; safety texts
  checked by native speakers before release.

## Credits

Lesson 5 of Care skills is adapted from "Restrictive practices in aged care" by the Aged Care
Quality and Safety Commission, © Commonwealth of Australia, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Other lessons are written in plain
English using Australian aged care volunteer training materials as a guide. The app is not
affiliated with any aged care provider or government body. If you hold rights to material used
here and want a change, please open an issue.

## Privacy

No accounts, no analytics, no tracking. Progress and settings stay on the device. Speech is
generated on the device by the system voices. The volunteer courses send nothing off the phone.
Full policy: [privacy page](https://flakyhunter.github.io/SayAgain/privacy.html).

## About me

Aleksander Matsko - QA Automation Engineer / SDET, Perth, Western Australia.
iOS and web test automation, API testing, AI-assisted QA workflows.

[LinkedIn](https://www.linkedin.com/in/aleks-matsko/) · [GitHub](https://github.com/flakyhunter)

## License

MIT
