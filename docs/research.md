# Research and deferred work

Last reviewed 31 December 2026 for [v0.8.0](../releases/v0.8.0.md). Use this alongside the [milestone audit](roadmap.md). A preview can ship a useful subset while the rest stays on the roadmap. Keep an item here until a linked review, test or release demonstrates the remaining work.

## Recommendation

Start with a short field test of the typed tutor and daily plans on Android and iPad. Try **First light** twice, choosing opposite replies about how you feel. In **A shared cup** try thanking a group, then one host. Record any documented reply the tutor declines, along with the prompt and its source. Finish a daily plan and return on a later day. Verify the retention count, old lesson position and offline playback after relaunch. Check the [device log](https://github.com/jinxgg-io/muaddib-android/issues/5) before duplicating a test.

Next, prototype **M9.2** with listen, record, compare and learner confirmation on the same scenes. Keep spoken grading disabled while collecting independent judgments. Develop **M9.3** scenarios one situation at a time where enough dialogue exists. Continue source review in parallel. Additional books can enrich the reading section without delaying speaking practice.

## Evidence still needed

| Work | What we can use today | What would move it forward |
| --- | --- | --- |
| M5.0 · Held dialogue and pronunciation | [Dialogue index](dialogue-index.csv) and [film audit](film-audit.csv). The audit leaves 94 previously unused paired references outside the pack, including repetitions, plus 13 unmatched background IDs. | Check alternate names, the three scene 99 mismatches, missing or audio-only lines, conflicting titles and sounds against corrected creator notes. Deduplicate repeats. Keep recitations, disputed chant interpretations and guessed translations out of grading. Require a documented recording before voicing the 17 silent film examples. |
| M5.1 and M6 · Grammar | The [tables and exercises](language-sources.md#m6--build) support constrained examples. | Review each new inflection, word order and sense against a cited table or complete attested example. A matching word alone cannot validate a new sentence. |
| M5.2 · Original novels | [Six text searches](book-review.md) found 25 named mentions in 23 passages and support 193 reading cards. | Review unlabelled dialogue, variant spellings and indirect translations by scene. Record edition and page. Keep Fremen culture, names and narrative terms separate from explicit Chakobsa attributions. |
| M5.3 · Dune and Part Two | Production guides and reference audio. The [screen checklist](language-sources.md#checking-a-scene-on-screen) is ready. | Review an identified cut from start to finish. Log cut, elapsed time, speaker, short sense and guide ID, including uncertain or omitted lines. Verify each claim of screen use against the performance. |
| M5.3 · Part Three, Prophecy and chant | The [creator directory](https://dedalvs.com/work/) was checked again on 31 December. We could verify directories for the first two films only. | Track each film or episode separately. Look for attributable dialogue sheets, recordings, reliable transcriptions and independent meaning evidence. A streaming download or a community interpretation alone does not establish a translation. |
| M5.4 · Later novels and supplements | [21-title ledger](book-review.md#expanded-universe), 20 synopses, 18 publisher excerpts, **0 complete volumes**. The first M5.4 pass landed in v0.7.0 after M6 and M7. | Prioritize a sample of **House Atreides** and **Tales of Dune**, then complete readable editions with passage locations. Keep the encyclopedia as secondary reference. Record individual stories and contributors. Check Hulasikali Wala, Hadith and the kindjal sense in context. |
| M7.1 · Experimental speech feedback | [Five vowels, 11 word targets, rhythm comparisons and five quiet-interval examples](voice-practice.md#m71-prototype). Development recordings were also used to choose targets. | Collect volunteered judgments on independent speakers, devices, noise and speech rates. Separate development speakers from evaluation speakers. Count correct cues, misleading cues and abstentions. Review consonant boundaries and alignment with an expert before expanding the comparison. |
| M8.1 and M9.0 · Real replies | Ten guided conversations and eight separate tutor scenes with 50 possible paths. Unrecognized wording stays unverified. | Test saved sessions, accessibility, failed input and accepted alternatives on devices. Track false rejections separately from unsupported answers. Add a documented alternative and a regression test together. |
| M9.1 · Learning outcomes | Delayed first attempts, streaks and weaknesses are recorded locally. | Observe several return intervals before tuning the queue. Check whether repeated misses crowd out other due cards. Compare first attempts and assisted attempts separately. A short streak cannot establish long-term retention. |

## Scheduled later in the roadmap

| Milestone | Scope and dependency |
| --- | --- |
| M7 and M7.1 · Speech assessment | Keep full phoneme recognition, word validation and sentence grades in research pending independent evaluation and an explicit policy for uncertain results. |
| M9.2 · Spoken conversation | Start with private self-comparison and a confirmed reply. Automatic speech input depends on demonstrated recognition quality and offline feasibility. |
| M9.3 · Immersive scenarios | Proposed situations include a market exchange, patrol, survival, negotiating water, a council and a worm encounter. Each needs sufficient sourced dialogue, coherent alternatives and a recovery path. |
| M2.1, M3, M4 and M10 · Testing and distribution | Finish physical Android upgrade and microphone checks, iPad checks and a closed beta. Review third-party source and audio permissions, privacy disclosures, accessibility, signing and store packaging before Google Play distribution. Swift Playground remains the iPad preview route. |

## How to record new evidence

Use one row per finding with the milestone, title and edition or cut, source URL or bibliographic reference, page or timestamp, speaker if known, short observation, confidence, decision and follow-up. Link the change and its test when resolved. Keep books, video, subtitle tracks, recordings and private study data out of the public repository. Share only short, necessary observations. No background telemetry or automatic upload is enabled.
