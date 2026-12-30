# Muad’Dib roadmap and coverage

Checked on 31 December 2026 against the original plans, release notes, [course](../apple/MuadDib.swiftpm/Resources/course.json), [platform checks](../.github/workflows/check.yml) and [device checklist](https://github.com/jinxgg-io/muaddib-android/issues/5). The numbering follows the development milestones. Release versions follow the APK update sequence.

**M5.4 was skipped between v0.5.0 and v0.6.0.** The first expanded-universe work appears in v0.7.0. Full-text review remains open. The audit found no other missing milestone number through M8. Several milestones changed scope.

| Milestone | First delivery | What exists | Remaining work |
| --- | --- | --- | --- |
| M0 · Foundation | [Prototype](https://github.com/jinxgg-io/muaddib-android/commit/b837786) | Public repo, shared course, validation, build checks | — |
| M1 · First lesson | Prototype | Offline learning, local persistence, review dates | — |
| M2 · Prototype | v0.1.0 | Two lessons, dictionary, flashcards, Explore, Android and iPad packages | — |
| M2.1 · Releases and testing | [v0.1.1](../releases/v0.1.1.md) and [v0.1.2](../releases/v0.1.2.md) | Automated previews, platform tests, issue forms, Windows deployment | Finish physical device records in [#5](https://github.com/jinxgg-io/muaddib-android/issues/5), especially iPad |
| M3 · Speaking | [v0.2.0](../releases/v0.2.0.md) and [v0.2.1](../releases/v0.2.1.md) | Ten lessons, offline audio, record and compare, stable signing and upgrade rehearsal | Earlier closed beta goal has no completion record |
| M4 · Vocabulary | [v0.3.0](../releases/v0.3.0.md) | 457 sourced entries at that release | The earlier Google Play launch goal remains open. Downloads are GitHub previews |
| M5.0 · Dialogue | [v0.4.0](../releases/v0.4.0.md) | Production lines, contextual forms, [recording index](dialogue-index.csv) | Continue to exclude unverified lines |
| M5.1 · Grammar | v0.4.0 | Written tables and sentence ordering | Further guided exercises landed in M6 |
| M5.2 · Original novels | [v0.4.1](../releases/v0.4.1.md) and [v0.4.2](../releases/v0.4.2.md) | Six complete text searches, 25 explicit mentions across 23 passages, 193 reading cards | Unlabelled speech can escape a text search |
| M5.3 · Film and television | [v0.5.0](../releases/v0.5.0.md) | [Production reference audit](language-sources.md#m53--film-review) for the first two films | End-to-end soundtrack checks against a specific cut, timecodes and speakers, plus Part Three and Prophecy |
| M5.4 · Expanded universe | [v0.7.0](../releases/v0.7.0.md) · partial | [21 sources](book-review.md#expanded-universe), 20 synopses, 19 samples through v0.9.0 and separate Red Plague notes, offline scanner | Full texts checked for 0 of 21. Track each edition and verify each proposed reading in context |
| M6 · Build | v0.5.0 | Guided sentence and grammar exercises through lesson 74 | Original conversation work moved to M8. Speech assessment moved to M7 |
| M7 · Speaking and listening | [v0.6.0](../releases/v0.6.0.md) | Isolated word playback, listening quiz, [five-vowel experiment](voice-practice.md) | Full phoneme recognition and validated spoken-word or sentence scoring remain open |
| M8 · Conversations | v0.7.0 | Ten three-turn scenarios, two branches each, adaptive recall, personal revision, word and prompt statistics | Answers use choices and typing. Speech remains self-assessed |

## Follow-up releases

| Milestone | Release | Delivered and tested | Remaining work |
| --- | --- | --- | --- |
| M8.1 · Conversation refinement | [v0.7.1](../releases/v0.7.1.md) | Per-turn recaps, retries, best per branch, unfinished scenes, recent-item rotation and progress while paused. Both engines exercise save and resume, replay and first-attempt accounting. | Test the new paths on physical devices and tune the revision order from feedback |
| M7.1 · Pronunciation prototype | v0.7.1–v0.9.0 · experimental | [Vowel focus](voice-practice.md#m71-prototype) on 11 words, relative timing cues and quiet-interval comparisons on five words. Local cue ratings, synthetic tests and development checks against the reference clips. | Collect independent speaker feedback, measure abstentions and errors, validate timing across accents and investigate phoneme alignment. Word and sentence grades remain out of scope for this prototype |
| M9.0 · Offline tutor | [v0.8.0](../releases/v0.8.0.md) | Eight contextual scenes, 50 paths, multiple replies, targeted corrections, history, translations and source links. Both engines test every path. | Gather documented alternate replies. Open-ended generation remains outside this tutor. |
| M9.1 · Daily learning | v0.8.0 | Personalized plans, spaced review, weakness detection, delayed retention, streaks and achievements. Both engines test return days and repeat submission. | Evaluate the scheduling order and longer-term recall with real learners. |
| M9.2 · Spoken conversations | [v0.9.0](../releases/v0.9.0.md) | Record, listen back, compare and confirm on 125 paths across 14 situations. Both engines test that a take is required and spoken replies cannot earn typed credit. | Check microphones and offline playback on devices. Automatic transcription and scoring remain research. |
| M9.3 · Expeditions | v0.9.0 | Six original roles, 75 routes through five or six turns, 12 endings, progress markers, independent checkpoints and transcripts. | Test scenario clarity, additional documented alternatives and returning after an interruption. |

## Next and intentionally deferred

See the [research register and recommendation](research.md) for the reason each item remains open, the evidence needed and the order to tackle it. Continue M5.3, M5.4 and M7.1 in parallel with device testing. M10 brings together the earlier closed-beta and distribution goals. Start with a closed test before store submission.

## How to close the open items

- For each expanded title, record the edition, actual text coverage and passage locations. Keep original novels, later fiction and secondary references distinguishable. Verify language and meaning before adding a term. Each new film exercise needs independent creator evidence.
- For screen dialogue, document the cut, timestamp, speaker and matching source. Maintain separate fields for a production line and an observed performance.
- For speaking assessment, test on held-out examples across speakers and microphones, including inconclusive results. Avoid inferring phoneme accuracy from duration or loudness.
- Keep physical-device results, closed testing and store distribution separate. A successful simulator run or a GitHub preview cannot certify those steps.

For each future preview, update this table with the delivered scope, the release link, test evidence and any remaining work.
