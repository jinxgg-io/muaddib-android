# How to check a word

## Film Chakobsa

Each speaking prompt has a stable recording ID. Lessons 1–6 use [Common Chakobsa Expressions](https://dedalvs.com/work/dune-part-two/misc/common_chakobsa_expressions.pdf) by David J. Peterson and Jessie Sams, page 1. Match the ID to their [recording index](https://dedalvs.com/work/dune-part-two/misc/audio/). For lessons 7–20, open the relevant [first film](https://dedalvs.com/work/dune/master_dune_dialogue.pdf) or [Part Two](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf) production document. Look up the exact MP3 filename, then compare the translation, phonetic line and literal gloss. The app’s Source control opens the corresponding PDF page.

| Lesson | Recording ID and PDF page |
| --- | --- |
| Meet a traveller | CCE_1 and CCE_3 |
| Thank your hosts | CCE_7 through CCE_10 |
| Answer a question | CCE_11 through CCE_14 |
| From dawn to dusk | CCE_4, CCE_5, CCE_6, CCE_2 |
| Check in with a friend | CCE_15 through CCE_17 |
| Get moving | CCE_19, CCE_18, CCE_20 |
| A familiar face | JESSICA_DUNE_10 p. 1, STILGAR_DUNE_2 p. 3, STILGAR_DUNE_17 p. 8 |
| Share the watch | GROUP_DUNE2_192 p. 1, NUN_DUNE2_44A p. 19, GROUP_DUNE2_195 p. 2 |
| Stay or leave | GROUP_DUNE2_194 p. 2, STILGAR_DUNE2_168A p. 11, STILGAR_DUNE2_11 p. 6 |
| At the worm nursery | ALIA_DUNE2_161 p. 38, JESSICA_DUNE2_106 p. 37, MKEEPER_DUNE2_107 p. 37 |
| Lessons 11–20 | See the lesson numbers and page references in the [film index](film-index.csv). |
| Explore | [STILGAR_DUNE2_157](https://dedalvs.com/work/dune-part-two/audio/STILGAR_DUNE2_157.mp3) [p. 52](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=52) |

The two [Dune](https://dedalvs.com/work/dune/audio/) and [Part Two](https://dedalvs.com/work/dune-part-two/audio/) audio indexes contain multiple languages. A matching filename alone cannot identify the language. The course keeps the documented forms separate by source. Contexts and English prompts are teaching examples. Terminal punctuation is optional in typed answers. Doubling a vowel or consonant can change the answer.

Download audio fetches 20 phrase sheet recordings, 157 master dialogue recordings and 256 background or battle cry recordings on request. The dictionaries reuse the same files for words in a shared line. The catalogue in course.json contains their digests, with no voice files in the repository. Review any changed recording against its document before replacing a digest. A missing download can be retried without losing saved clips.

The dialogue example uses a production reference recording. A final movie performance may differ. [Some Dune Vocab](https://dedalvs.com/work/dune-part-two/misc/some_vocab.pdf) supplies the three ungraded desert terms. The [pronunciation guide](https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf) and [grammar tables](https://dedalvs.com/work/dune-part-two/misc/chakobsa_tables.pdf) help check sounds and word forms.

## M5.2 · Original novels

The [book review guide](book-review.md) records six complete EPUB text searches, 25 explicit mentions across 23 passages and the limits of the method. Select a volume to see its ISBN and page notes. The 193 reading cards retain all 93 earlier bookmark IDs. A text match identifies a spelling in a volume. The primary source on each card supplies the teaching context.

## Current dialogue and grammar coverage

The [shared course](../apple/MuadDib.swiftpm/Resources/course.json) keeps the first 20 lessons in their original order. Lessons 21–38 introduce 54 lines. Forty of these have a word order exercise. A recording documents a production reading. It does not establish that the line survived editing or that an actor delivered it this way.

| Collection | Entries | Contents |
| --- | ---: | --- |
| Film | 772 | 116 speaking prompts, 428 word forms, 202 background and battle cry cards, 2 further recorded phrases and 24 written examples |
| Grammar | 196 | 7 independent pronouns, 94 distinct noun spellings and 95 verb spellings |
| Literary | 9 | Terms, names and fragments linked to explicit language attributions |
| Fremen | 94 | Fremen expressions, names, customs and desert terminology |
| Novel | 90 | Other terms explained in context without a Chakobsa attribution |

The 1,161 entries have 1,138 distinct case-insensitive strings. Across Film and Grammar there are 667 single-word spellings after removing sentence punctuation and ignoring case. Inflections, titles and names count as forms. The number of roots is smaller. **Dialogue** finds the 54 new speaking prompts plus 202 more lines. **Lessons** finds all 116 speaking prompts. The 36 grammar prompts reuse spellings from the reference tables.

### What the dialogue index covers

The [dialogue index](dialogue-index.csv) records a row per recording ID. Append the document path to [the production archive](https://dedalvs.com/work/) and use the PDF page, counting from one. The index chooses one location for a repeated ID.

- The latest revisions of 30 [Part Two background dialogue sheets](https://dedalvs.com/work/dune-part-two/walla/) cite 287 distinct IDs. Of those, 283 match the [audio listing](https://dedalvs.com/work/dune-part-two/walla/audio/) exactly. Three scene 99 filenames differ by a letter, and one miscellaneous line lacks a matching file. No guesses were made to pair them. The nine audio-only IDs include the three possible counterparts, one other scene line and five Sardaukar files.
- The [first film’s Fremen battle cries](https://dedalvs.com/work/dune/misc/battlecries.pdf) add 17 IDs. Their [recordings](https://dedalvs.com/work/dune/audio/) use a separate directory.
- Of the 300 exact matches, 54 enter lessons and 202 enter the dictionary as references. Another 31 repeat spellings, seven recitations remain outside the course, five show phonetic conflicts and one has a conflicting recording title. See the entries for scene 23 line 2 and scene 29 line 7. A held item has no score or download.
- For each selected clip, the review compared the recording ID, file title, written line, pronunciation guide and English cue. Two missing letter pairs in the extracted text were resolved against both the title and phonetic guide. Decoding the file metadata and pinning the bytes check file identity. A native speaker or independent linguist has yet to review the course.
- The written examples come from [Dune production notes](https://dedalvs.com/work/dune/misc/) and [Part Two production notes](https://dedalvs.com/work/dune-part-two/misc/), including the Fremen background sheet, inscriptions and translation requests. Follow each card to the individual PDF. Two of the 19 examples now have matching master recordings. The remaining 17 are silent. Another seven written examples were added in v0.9.0.

## M5.3 · Film review

The [audit](film-audit.csv) records a decision for each of the 127 previously unused references with matching index entries, plus 13 background IDs that lacked a partner. Join on recording ID to find the page in the [film index](film-index.csv) or [dialogue index](dialogue-index.csv). A reference counts once even when several words share it.

| Source | Previously unused | Newly linked | Remaining outside the pack |
| --- | ---: | ---: | ---: |
| Dune master dialogue | 24 | 4 | 20 |
| Part Two master dialogue | 43 | 13 | 30 |
| Background and battle cries with exact ID pairs | 60 | 16 | 44 |
| Total | 127 | 33 | 94 |

The 17 master recordings support 86 additional contextual word forms. Two of those recordings also supply audio for previously written phrases. The 16 background recordings add 16 whole-line cards. Newly added recordings passed an audio decode check. The audit groups repeated forms, special Voice commands, alternate takes and uncertain matches separately. A conflicting title or a similar filename needs further evidence before a clip can enter the course.

For doubled consonants written with two letters, the [pronunciation guide](https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf) repeats only the first letter in ordinary spelling. The pronunciation line may write out both sounds. Other consonant mismatches remain on hold. Related spellings help with search. For example, **Qithlasha** finds **Qithlas-ha**, with the lesson spelling retained for grading.

The [creator archive](https://dedalvs.com/work/) was checked again on 31 December 2026. We found production guides for the first two films. We could not verify an equivalent public dialogue guide for *Dune: Part Three* or *Dune: Prophecy*. Both remain outside the scored course. The screen status for each row in this audit is unchecked.

### M5.3 follow-up in v0.9.0

Scene 112 in the [Part Two production guide](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=49) has a recording ID on PDF page 48 and the translation, sound guide and gloss on page 49. In the [Imaginary Worlds interview](https://static1.squarespace.com/static/5f9f06c44dd1ed19b7080797/t/65fdcee38396e65a1e391bf3/1711132387986/When%2BAll%2BIs%2BSaid%2Bin%2BDune%2Btranscript.pdf#page=15), David J. Peterson and Jessie Sams discuss the elapsed-time expression and the choice of walking as a metaphor for age (pp. 14–16). They also discuss background speech that can go unsubtitled (p. 17). Checking subtitles alone will miss some material.

We added six contextual forms, *jahaash*, *kalagash*, *nairgevi*, *barthaa*, *wadzih* and *uuth*, plus the age expression as one unit. In particular, keep the directional and possessive meaning of *kalagash* together. Read *wadzih* in contrast with the existing card for *vadzih*. The sound guide and word-by-word gloss take precedence over inconsistent transcriptions in the interview.

All seven cards are written examples. PAUL_DUNE2_146B still exceeds the per-clip limit. It remains outside the audio pack and no timestamp or screen credit was inferred. The earlier film audit is a recording inventory. The seven additions do not change the counts of clips, isolated word targets or scored prompts.

## M6 · Build

**Sentences** uses 36 previously sourced examples. Each has a missing-word question, a word bank with one spare tile and an English prompt for written recall. The first lesson contrasts the addressee in two similar lines. Later lessons cover negation, questions, directions, requests and commands. The source button on feedback opens the specific example. These drills test reproduction of one documented answer. Other translations may exist.

**Forms** uses 36 targets from the grammar tables. Each exercise gives a starting form and asks for a change in person, role, number, aspect or voice. The next round asks for the target without choices. In Grammar, choose a family to see related forms for one of the eight nouns or two verbs, or to practise the independent pronouns as a group. The displayed family names use a reference form from the table.

The five exercise types each add 36 scheduled skills. Their keys include the exercise type, so the 346 earlier scores stay independent. The dictionary, sentence builder and form questions work offline. For offline playback after a sentence answer, save the pack in Speak.

### Using the grammar tables

Lessons 39–50 use David J. Peterson’s [Chakobsa Reference Grammar](https://dedalvs.com/work/dune-part-two/misc/chakobsa_tables.pdf). PDF page 1 lists independent pronouns. Pages 1–3 give six cases in two numbers for eight nouns. Pages 4–5 give forms of the verbs for sleeping and measuring. Identical spellings share a grammar card. For example, the same written form for well-dipper has three roles in the singular. The accusative carries final stress. Search **water**, **heart**, **sleep** or **measure** in Grammar to compare the forms. English glosses summarise usage, and an English tense is only a cue for the aspect being practised.

## Checking a scene on screen

The production indexes cover material supplied for the films. No film or television soundtrack has been checked end to end. Production alternatives, unused lines and differences in performance are possible.

When reviewing a scene, keep a private note of the title, release year or season and episode, platform, elapsed time, speaker and brief meaning. Use the original audio. For the first two films, compare the entry with the [film index](film-index.csv), [dialogue index](dialogue-index.csv) and linked creator material. Treat the caption as a clue to meaning. Assign words, pronunciation and stress only when the evidence supports them. Mark a line as heard on screen only after checking that specific cut.

Keep *Dune: Prophecy* observations separate by episode. A match with a film word needs its own context. No equivalent creator dialogue sheet for the series has been verified here. Keep uncertain hearings out of scored exercises and leave streaming video, audio and subtitle files out of the repository.

## M4 baseline (v0.3.0)

The [v0.3.0 course](https://github.com/jinxgg-io/muaddib-android/blob/v0.3.0/apple/MuadDib.swiftpm/Resources/course.json) contained 62 lesson entries and 395 reference entries. The dictionary joins them by stable ID. A spelling can occur in two collections. There are 457 entries and 454 distinct case-insensitive spellings across the collections. This count includes different grammatical forms, titles and phrases.

| Collection | Entries | Evidence |
| --- | ---: | --- |
| Film lessons | 62 | Phrase sheet or production dialogue, including hesitations and alternate forms where documented |
| Film words in context | 328 | Word position, stress and contextual meaning from the dialogue transcription, phonetic line and gloss |
| Written film forms | 14 | Twelve forms in the grammar tables and two on the vocabulary sheet |
| Literary Chakobsa | 4 | A word, a term and two untranslated fragments identified in narrative context |
| Fremen terminology | 49 | Glossary headings in the first novel, including equipment, cultural terms and greetings |

The 342 film word entries are individual written forms. Another 17 lesson entries are one word long, giving 359 distinct one-word film entries. The remaining 45 lesson entries are phrases. Search **water** and compare *ekkeri*, *ekker* and *ekkerish*. A gloss applies to the occurrence on the card. Parenthesised English words in the source can express grammar without corresponding to separate Chakobsa words. Capital syllables mark stress. A context clip plays the full line, sometimes repeated. Count words in the transcribed line, starting at one. Only the 62 lesson items enter scored exercises and the speaking recorder.

The [film index](film-index.csv) lists all 207 distinct MP3 references printed in the two production PDFs, including 42 in the first film and 165 in the second. The film number selects the document, and the page is the PDF page. Add the .mp3 extension to the recording ID. The remaining columns identify lessons, count dictionary forms and flag the Explore example. An empty lesson number and two zeroes mean the file is outside the current pack. Some lines are in other languages, have unclear alignment or duplicate forms already covered. Some recordings are unavailable. The index tracks coverage without assuming that every line is Chakobsa. The app includes neither a full script nor film audio.

For the original M4 book entries, the source was Frank Herbert’s [Dune](https://dunenovels.com/dune/), 40th anniversary edition, Ace, 2005. Book details opens the publisher’s title page. The source on each card gives an edition-independent scene or glossary heading. In Book I, find Jessica’s encounter with Mapes and the crysknife. In Book II, find the kerchiefs after Jessica meets Stilgar and her reflection on the word for a settlement. The two fragments have no direct English translation in those passages. For the other 49 terms, find the heading in *Terminology of the Imperium*. Literary and Fremen entries have no generated voice or inferred film pronunciation. M4 did not cover subsequent novels or expanded stories.

## Adding new material

- For a line heard in a film, record the film, cut, timestamp and speaker. Match it against the [first film’s dialogue](https://dedalvs.com/work/dune/master_dune_dialogue.pdf) or [Part Two’s dialogue](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf), then compare the translation, phonetic line, word-by-word gloss and reference recording. A subtitle alone can translate an entire sentence without identifying an individual word.
- For [Frank Herbert’s six novels](https://dunenovels.com/frank-herbert/), record the title, edition, chapter and passage location. Start with the Chakobsa entry in the first novel’s *Terminology of the Imperium*. Check whether the narrator actually identifies the language. Fremen usage by itself does not establish a film Chakobsa translation.
- Keep the [later novels by Brian Herbert and Kevin J. Anderson](https://dunenovels.com/the-butlerian-jihad/) in a separate bibliography. A book term can appear as a reading note with a citation. Require a film-language source before teaching it as a film expression.

Keep uncertain hearings, fan interpretations and chants out of grading. Cite the source and uncertainty. If a reviewed answer changes, increment its revision to keep old review results separate. Keep recordings on their source site unless redistribution has been cleared.
