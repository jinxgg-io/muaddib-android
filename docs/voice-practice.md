# M7 and M7.1 · Speaking and listening

## A first session

Open **Speak → Words**. Search for **water** and select **ekkeri**. Play the word at normal speed and again at 0.75×. Tap **Record**, say it once and stop. If prompted for microphone access, grant permission and tap **Record** again. The two rows show how long the example and your take lasted, with bars for louder and quieter parts. Each row uses its own time and volume scale. Try to hear the double consonant on **Compare both**. The first voice is the reference.

In **Speak → Quiz**, play the clip to the end and choose an English meaning. Listen again at either speed if needed. Each round draws up to five different prompts. When any lesson audio is saved, the quiz draws only from that subset. With zero saved prompts, streaming requires a connection. Correct answers and attempts are saved on this device. **Retry missed** does not change those totals. Ending a round keeps answers already given. The 526 scheduled skills and the written lesson queue stay independent.

In **Speak → Vowels**, choose **i**. Listen to the example word, then record just the vowel. Hold it steadily for about one second. A result of **i** means that the acoustic estimate agreed with the target. It gives no assessment of the whole word. You can compare the sound in a different word or try a quieter room if results vary. See David J. Peterson’s [pronunciation guide](https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf) for articulation, length and consonants.

## What is in the course

There are 377 playback selections. Phrases has the original 116 lesson prompts. Words has 292 single-word targets, including 31 of those prompts, 26 other whole-word recordings and 235 selections from longer recordings. A card for a word used in context retains its original gloss. The Dictionary still plays the full source clip. The spoken lesson picker shows only the 38 source lessons. A written Build or Grammar exercise never indexes the voice list.

The shared course records a start and end in milliseconds, duration and a short relative energy profile for each target. Each selection is keyed by a dictionary ID. Use the card’s clip ID and [source index](language-sources.md) to trace the audio. The course pins the original clip digest. No production audio is bundled in either application.

Whole-prompt selections use one reading. For context words, the slower pass often has clear pauses. We compared the number and order of separated sounds against the source text and the word position on the card. The first word of the water example was selected separately because a later compound splits across pauses. Boundaries are estimates. Some consonants may sound clipped, some examples have background noise, and coarticulation may change how a word sounds. Keep the whole clip available for comparison. Recheck all dependent selections if a source changes.

## How feedback works

Both engines downsample microphone audio to 8 kHz, measure 10 ms energy bins and remove quiet edges. Short and long cues compare the active duration against 72% and 138% of the example. Those are practice thresholds. A different pace can be legitimate. The bars show relative energy and cannot determine correct stress or meaning. Very short, low-level and clipped takes prompt another attempt.

The experimental vowel estimator tests periodicity in 40 ms frames, fits a tenth-order linear predictive model and compares two resonances with five approximate vowel targets. It requires at least six agreeing frames and a 60% share of eligible frames. It can abstain. A high or low voice, a different accent, noise or a phone’s microphone processing may shift the result. It cannot transcribe speech, recognize consonants or judge short versus long vowels. It has not been validated on a representative speaker population.

## M7.1 prototype

**Speak → Words → Vowel focus** opens eleven short examples. Record one full word with a brief silence on each side. Listen at normal speed to compare duration. Slow playback is for hearing detail. The target durations always come from normal playback. The original **Vowels** tab remains an isolated-sound exercise.

| Sound | Example and approximate steady portion |
| --- | --- |
| a | thaa 300 ms, wa 320 ms |
| e | e 360 ms, ne 240 ms, she 280 ms |
| i | Shi 240 ms, gif 180 ms, bii 540 ms, vii 560 ms |
| o | noqcho has two syllables with o. Only the dominant sound is reported |
| u | hu 220 ms |

The app estimates the strongest vowel category in the take using the same frame classifier as the isolated exercise. For words, the active part must last two seconds or less. A stable interval needs five matching frames in addition to the overall voting threshold. Consecutive 40 ms frames overlap by 20 ms. The estimator can bridge at most two uncertain frames, stopping at silence or a different vowel. When the target matches, we compare the longest stable interval with the example using the same 72% and 138% bounds as the pacing cue. Each estimate describes the portion the classifier could track. It cannot establish the phonemic length of a vowel across different words or speaking rates. A weak signal, clipping or an ambiguous estimate can prevent feedback.

Outside the vowel and consonant targets, when both recordings last at least 400 ms, we compare the longest internal quiet stretch and the relative centre of energy of the two loudness profiles. A difference of at least 180 ms in the quiet stretch takes priority over an energy shift exceeding ten percent of the recording. A quiet stretch could include a consonant. Loudness cannot confirm stress placement. Shorter clips retain basic timing feedback.

### Consonant timing in v0.8.0

In **Speak → Words → Consonant timing**, select a word and make one recording. The target is a low-energy interval within a single example. Voice activity, speech rate, the microphone and the room all affect this measurement. A different duration is a prompt to compare by ear. There is no correct interval or pass threshold for a speaker.

| Reference | Quiet interval |
| --- | ---: |
| eddem | 250 ms |
| ekkeri | 230 ms |
| itthuz | 380 ms |
| addaam | 240 ms |
| Rukki | 180 ms |

On the existing 8 kHz analysis signal the app counts consecutive 10 ms frames below 14% of peak RMS, with at least four frames at or above 25% of peak on each side. It requires one interval between 30 and 500 ms and at most two seconds of active audio. It skips competing dips, clipping and failed quality checks. Both platforms test synthetic single and multiple dips. All five Android reference measurements agreed at 16 kHz and 44.1 kHz. We selected the examples using those same recordings. See the [independent testing plan](research.md#evidence-still-needed).

### Development checks

We verified the 433 file digests and ran the Android analyser over the 377 practice selections at 16 kHz and 44.1 kHz. At each rate, 343 selections had comparable timing profiles and 23 were too short for rhythm analysis. The 11 focus examples produced their expected vowel. The ten hold references come from the 44.1 kHz pass. These same examples were used to select the targets. Agreement is a consistency check only. Accuracy on independent speakers is unknown.

No audio model download is required. Neither the microphone take nor its measurements enter the study journal. First-attempt statistics measure text replies. The prototype cannot verify the words spoken, assess consonants, or grade a spoken sentence.

### Further checks in v0.9.0

The Android word analyser was also run in vowel focus mode on every remaining practice spelling with a single written vowel nucleus (a single a, e, i, o or u, optionally doubled). The selection excludes the 11 existing focus words. On *Ats*, *Sah*, *ish*, *chos*, *nat*, *zih*, *than*, *ker*, *sa*, *ru*, *ho*, *lek* and *sot*, all 13 results at each of 16 kHz and 44.1 kHz were inconclusive. The two rates use the same source clips. This is a coverage check on development material and gives no independent accuracy estimate. No new vowel targets were enabled. Keep the existing confidence and duration checks until independent evaluation.

When feedback is available, **Rate this cue** offers Useful, Misleading or Unsure. The app counts at most one voluntary judgment per take locally, grouped by vowel, quiet interval or pacing. See **Speak → Your cue feedback** after rating a cue. Clear those counts without changing progress. The counters omit audio, words, dates and acoustic measurements. They reflect perceived usefulness only.

In an expedition or the conversation tutor, **Speak reply** lets the learner choose the intended meaning and use the same recorder. A take is required for confirmation, but the learner determines its content and quality. Returning to the scene restores the selected intent and requires a fresh recording. A fallback to typed input after revealing the reference is assisted. No speech result enters recall scheduling.

### Physical device checklist

1. Save all recordings. Enable airplane mode and open **Words → Vowel focus**. Try **bii**, then **hu**. Compare your take with the reference at normal speed.
2. Repeat a word with a shorter vowel, then leave the microphone quiet. Check for an appropriate cue or an inconclusive result. Note the word, device and displayed result if feedback seems wrong. Keep recordings private.
3. In Phrases try a line first smoothly, then with a long break. Revisit **Progress** and confirm the voice exercises left all recall scores unchanged.
4. With audio saved, open Market at dawn and speak a reply in airplane mode. Compare both recordings, then change the reply. Verify the old take is gone. Deny microphone access and switch to typing. Background the app during another take and verify that resuming requires a new recording.
5. Rate a cue, try to rate it twice and check the totals after reopening. Clear the totals, then check the lesson position and bookmarks.

## Testing

The Kotlin and Swift suites use synthetic resonances at two pitches and check quiet and clipped input. Two short synthetic vowel fixtures in the Android test package exercise MP3 and AAC decoding. They are excluded from the released APK. Automated tests also cover quiz choices, partial packs, retries and saved counters. For a device check, enable airplane mode after saving the audio pack. Compare a word and a phrase, deny microphone access and take a quiz, then grant access and try each vowel. Leave Speak and check that the temporary take is gone.
