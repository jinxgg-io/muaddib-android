# M7 · Speaking and listening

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

## Testing

The Kotlin and Swift suites use synthetic resonances at two pitches and check quiet and clipped input. Two short synthetic vowel fixtures in the Android test package exercise MP3 and AAC decoding. They are excluded from the released APK. Automated tests also cover quiz choices, partial packs, retries and saved counters. For a device check, enable airplane mode after saving the audio pack. Compare a word and a phrase, deny microphone access and take a quiz, then grant access and try each vowel. Leave Speak and check that the temporary take is gone.
