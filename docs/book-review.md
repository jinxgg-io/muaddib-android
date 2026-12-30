# Original novels · M5.2

In **Dictionary → Books**, choose a title and open a card. The scene description helps locate the passage in different editions. Follow the publisher link and select **Read Sample**. Bookmarks carry across volumes. **Review → Books** offers the same title filter for ungraded flashcards.

## Evidence and limits

On 30 December 2026 the review covered Penguin Random House’s public **samples** for all six novels. No complete Kindle edition was scanned. These counts describe the current selection. They cannot establish how many Chakobsa words a whole book contains.

| Book and sample | Term and scene pairs | Cards available | Starting point |
| --- | ---: | ---: | --- |
| [1 · Dune](https://www.penguinrandomhouse.com/books/352036/dune-movie-tie-in-by-frank-herbert/#excerpt) | 12 | 63 | The Reverend Mother’s test of Paul |
| [2 · Dune Messiah](https://www.penguinrandomhouse.com/books/342568/dune-messiah-deluxe-hardcover-edition-by-frank-herbert/#excerpt) | 12 | 12 | Bronso’s interview and the account of Paul’s training |
| [3 · Children of Dune](https://www.penguinrandomhouse.com/books/301807/children-of-dune-deluxe-hardcover-edition-by-frank-herbert/#excerpt) | 28 | 28 | The twins greet their aunt in Sietch Tabr |
| [4 · God Emperor of Dune](https://www.penguinrandomhouse.com/books/301811/god-emperor-of-dune-by-frank-herbert/#excerpt) | 12 | 12 | Benotto’s announcement and the forest chase |
| [5 · Heretics of Dune](https://www.penguinrandomhouse.com/books/303821/heretics-of-dune-by-frank-herbert/#excerpt) | 15 | 15 | Lucilla notices the names Schwangyu avoids |
| [6 · Chapterhouse: Dune](https://www.penguinrandomhouse.com/books/304602/chapterhouse-dune-by-frank-herbert/#excerpt) | 13 | 13 | Odrade’s celebration and the buildings at Central |

The 92 references cover 52 different cards. Two of the 53 earlier first-novel cards appear in the first sample. Additional cards recur across books. Across the six titles there are 93 distinct cards. Each sample reference records one scene per term and volume. Reading the surrounding context eliminated three false matches. Two bibliographies mention a different title containing “Maker”, and a landscape description uses “scattering” for vegetation.

**Literary Chakobsa** includes the name Ghanima. The narrator identifies the language of her exchange with Alia and explains the play on her name. The dialogue appears in English. The name alone gives us no reliable spoken sentence or film pronunciation.

**Fremen terminology** includes Ulot. The narrator attributes the meaning of this name to the Fremen tongue without specifying Chakobsa. The earlier glossary entries remain available in the first novel.

**Novel vocabulary** contains 38 other reading aids, including imperial ranks and Bene Gesserit terms. These cards explain a use in a scene. They make no claim about the original language of a word. All book cards remain silent and outside the scored speaking course.

## Kindle connected to Windows 11

For a Kindle attached over USB, download [Review-Kindle.cmd](https://github.com/jinxgg-io/muaddib-android/blob/main/tools/windows/Review-Kindle.cmd) with GitHub’s **Download raw file** button. This standalone launcher was added after the v0.4.1 ZIP. It uses Windows PowerShell 5.1, with no Python installation or execution policy changes.

1. Unlock the reader, connect a USB data cable and select file transfer if asked. Confirm that you can see the Kindle in **File Explorer → This PC**.
2. Save the launcher in a writable folder on your PC. Double-click it to look for **documents → My Clippings.txt**. It checks mounted drives and Kindle portable devices, including devices with an intermediate storage folder. You can also drag a local copy of My Clippings.txt onto the launcher.
3. Review the counts for all six titles. If there are matches, a new folder beside the launcher contains **Dune-review.json** with counts and clue locations. It contains no passages. Press Enter to skip the optional private text export. Choosing **y** also saves **Dune-highlights-private.txt** for your own inspection.
4. To check a candidate, locate the passage, verify the edition and share just the relevant short excerpt with its location. The counts alone cannot establish a translation. Keep the mixed clippings file private.

The launcher reads only the clippings file. Portable-device transfer temporarily stages that file on the PC and deletes the temporary copy after reading. It never writes to the Kindle, opens a protected ebook or uploads a file. It accepts English highlight records with a recognised title, ignores notes and bookmarks, and removes identical repeats at the same location. Unrecognised editions, omnibus headings and other languages can produce empty results. Use the individual notebook option below if needed. Zero matching highlights says nothing about which titles are on the device.

## Check a readable file on Windows

1. Download the Book Review ZIP from [the release](https://github.com/jinxgg-io/muaddib-android/releases/tag/v0.4.1) and extract it to a writable folder. Keep private reading files outside the public checkout.
2. With Python 3.10 or later installed, double-click **Review-Books.cmd**. The Windows file picker uses the standard Python Tk component. No extra packages or account access are needed.
3. Choose a readable TXT file, an exported HTML notebook, My Clippings.txt or an unencrypted text EPUB. Enter the book number from the table. Use one book per run. For individual files you select the title yourself. Check that the input really belongs to that title.
4. Open the numbered JSON report in the extracted folder. The tool refuses to overwrite a report. Move the old one before repeating the same volume.

Alternatively, open a terminal in the extracted folder and use the command line.

~~~sh
python book_review.py --book 3 --out children-review.json "children-highlights.html"
~~~

The tool has no network operations. It records the selected title, counts, matching labels from the built-in list, and locations. It omits filenames, paths, account details and source sentences. Review any report before sharing. All locations refer to the supplied input. TXT uses line numbers. HTML uses extracted text blocks. EPUB uses reading order and text blocks. The reader counts words by splitting whitespace. It reads UTF-8 or BOM-marked UTF-16. It rejects encrypted EPUBs and limits input and expanded EPUB text to 32 MiB.

For a mixed My Clippings.txt file the tool accepts English highlight records with a matching book heading. It skips unrelated titles and personal notes. Edition subtitles or a different interface language can prevent a match. If that happens, use a single-book export. HTML is treated as one document, so remove any personal annotations before scanning if you want to exclude them from match counts.

## How to interpret a report

- **review** points to language markers and possible explanations. Inspect the passage for a speaker, an explicit language attribution and a reliable meaning. English dialogue can identify a language without supplying its original words.
- **terms** counts known spellings and gives up to three sample locations each. Punctuation variants in apostrophes and hyphens are normalised. Phrases split across blocks, scans without text, inflected variants and unfamiliar spellings can be missed.
- Record the edition, scene and a short relevant excerpt privately for new candidates. A location report by itself cannot verify a new translation. Do not commit book files, exported highlights or private reports. Only reviewed terms, original notes and references belong in the shared course.

A highlight export covers selected passages only. An empty result gives no evidence that the whole novel lacks Chakobsa.
