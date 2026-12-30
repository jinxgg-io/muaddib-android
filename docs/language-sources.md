# How to check a word

## Film Chakobsa

Each scored expression has a stable recording ID. Lessons 1–6 use [Common Chakobsa Expressions](https://dedalvs.com/work/dune-part-two/misc/common_chakobsa_expressions.pdf) by David J. Peterson and Jessie Sams, page 1. Match the ID to their [recording index](https://dedalvs.com/work/dune-part-two/misc/audio/). For lessons 7–20, open the relevant [first film](https://dedalvs.com/work/dune/master_dune_dialogue.pdf) or [Part Two](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf) production document. Look up the exact MP3 filename, then compare the translation, phonetic line and literal gloss. The app’s Source control opens the corresponding PDF page.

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

Download audio fetches 20 phrase sheet recordings and 140 production recordings on request. The dictionaries reuse the same files for words in a shared line. The catalogue in course.json contains their digests, with no voice files in the repository. Review any changed recording against its document before replacing a digest. A missing download can be retried without losing saved clips.

The dialogue example uses a production reference recording. A final movie performance may differ. [Some Dune Vocab](https://dedalvs.com/work/dune-part-two/misc/some_vocab.pdf) supplies the three ungraded desert terms. The [pronunciation guide](https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf) and [grammar tables](https://dedalvs.com/work/dune-part-two/misc/chakobsa_tables.pdf) help check sounds and word forms.

## Reading the M4 dictionary

The [shared course](../apple/MuadDib.swiftpm/Resources/course.json) contains 62 lesson entries and 395 reference entries. The dictionary joins them by stable ID. A spelling can occur in two collections. There are 457 entries and 454 distinct case-insensitive spellings across the collections. This count includes different grammatical forms, titles and phrases.

| Collection | Entries | Evidence |
| --- | ---: | --- |
| Film lessons | 62 | Phrase sheet or production dialogue, including hesitations and alternate forms where documented |
| Film words in context | 328 | Word position, stress and contextual meaning from the dialogue transcription, phonetic line and gloss |
| Written film forms | 14 | Twelve forms in the grammar tables and two on the vocabulary sheet |
| Literary Chakobsa | 4 | A word, a term and two untranslated fragments identified in narrative context |
| Fremen terminology | 49 | Glossary headings in the first novel, including equipment, cultural terms and greetings |

The 342 film word entries are individual written forms. Another 17 lesson entries are one word long, giving 359 distinct one-word film entries. The remaining 45 lesson entries are phrases. Search **water** and compare *ekkeri*, *ekker* and *ekkerish*. A gloss applies to the occurrence on the card. Parenthesised English words in the source can express grammar without corresponding to separate Chakobsa words. Capital syllables mark stress. A context clip plays the full line, sometimes repeated. Count words in the transcribed line, starting at one. Only the 62 lesson items enter scored exercises and the speaking recorder.

The [film index](film-index.csv) lists all 207 distinct MP3 references printed in the two production PDFs, including 42 in the first film and 165 in the second. The film number selects the document, and the page is the PDF page. Add the .mp3 extension to the recording ID. The remaining columns identify lessons, count dictionary forms and flag the Explore example. An empty lesson number and two zeroes mean the file is outside the current pack. Some lines are in other languages, have unclear alignment or duplicate forms already covered. Some recordings are unavailable. The index tracks coverage without assuming that every line is Chakobsa. The app includes neither a full script nor film audio.

For the book entries, use Frank Herbert’s [Dune](https://dunenovels.com/dune/), 40th anniversary edition, Ace, 2005. Book details opens the publisher’s title page. The source on each card gives an edition-independent scene or glossary heading. In Book I, find Jessica’s encounter with Mapes and the crysknife. In Book II, find the kerchiefs after Jessica meets Stilgar and her reflection on the word for a settlement. The two fragments have no direct English translation in those passages. For the other 49 terms, find the heading in *Terminology of the Imperium*. Literary and Fremen entries have no generated voice or inferred film pronunciation. Subsequent novels and expanded stories are outside this release.

## Adding new material

- For a line heard in a film, record the film, cut, timestamp and speaker. Match it against the [first film’s dialogue](https://dedalvs.com/work/dune/master_dune_dialogue.pdf) or [Part Two’s dialogue](https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf), then compare the translation, phonetic line, word-by-word gloss and reference recording. A subtitle alone can translate an entire sentence without identifying an individual word.
- For [Frank Herbert’s six novels](https://dunenovels.com/frank-herbert/), record the title, edition, chapter and passage location. Start with the Chakobsa entry in the first novel’s *Terminology of the Imperium*. Check whether the narrator actually identifies the language. Fremen usage by itself does not establish a film Chakobsa translation.
- Keep the [later novels by Brian Herbert and Kevin J. Anderson](https://dunenovels.com/the-butlerian-jihad/) in a separate bibliography. A book term can appear as a reading note with a citation. Require a film-language source before teaching it as a film expression.

Keep uncertain hearings, fan interpretations and chants out of grading. Cite the source and uncertainty. If a reviewed answer changes, increment its revision to keep old review results separate. Keep recordings on their source site unless redistribution has been cleared.
