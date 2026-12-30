"""Private, offline concordance for one readable novel or notebook at a time."""
from collections import Counter, defaultdict
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote
from xml.etree import ElementTree as ET
import argparse
import json
import posixpath
import re
import sys
import unicodedata
import zipfile

LIMIT = 32 * 1024 * 1024
BASE = Path(__file__).resolve().parent
MARKERS = ("Chakobsa", "Chakobsa language", "hunting language", "hunting tongue",
           "battle language", "battle tongue", "Fremen language", "Fremen tongue",
           "Fremen word", "in Fremen", "in Chakobsa", "Bhotani", "Bhotani Jib",
           "old Fremen", "means", "meaning of", "translated as", "literally")


def catalogue():
    path = BASE / "book_terms.json"
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    data = json.loads((BASE.parent / "apple/MuadDib.swiftpm/Resources/course.json").read_text(encoding="utf-8"))
    return {"titles": [b["title"] for b in data["books"] + data["expanded"]],
            "sources": ["Original novel"] * len(data["books"]) +
                       [f"Expanded · {b['kind']}" for b in data["expanded"]],
            "terms": [t["text"] for t in data["reference"] if t["category"] in ("Literary", "Fremen", "Novel")]}


def normal(text):
    return " ".join(unicodedata.normalize("NFKC", text).casefold().translate(
        str.maketrans("’‘‐‑–", "''---", "\u00ad")).split())


def decode(raw):
    return raw.decode("utf-16" if raw.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig")


class VisibleText(HTMLParser):
    """Read paragraphs as text. Never follow links, load media or execute scripts."""
    def __init__(self):
        super().__init__()
        self.skip = 0
        self.content = []

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "head"):
            self.skip += 1
        if not self.skip and tag in ("div", "p", "br", "li", "h1", "h2", "h3", "tr", "section"):
            self.content.append("\n")

    def handle_endtag(self, tag):
        if tag in ("script", "style", "head") and self.skip:
            self.skip -= 1

    def handle_data(self, data):
        if not self.skip:
            self.content.append(data)


def html_text(raw):
    parser = VisibleText()
    parser.feed(decode(raw))
    parser.close()
    return [s.strip() for s in "".join(parser.content).splitlines() if s.strip()]


def epub(path):
    with zipfile.ZipFile(path) as archive:
        if "META-INF/encryption.xml" in archive.namelist() or any(z.flag_bits & 1 for z in archive.infolist()):
            raise ValueError("This EPUB declares encrypted resources. Choose a readable export.")
        budget = LIMIT

        def read(name):
            nonlocal budget
            budget -= archive.getinfo(name).file_size
            if budget < 0:
                raise ValueError("EPUB text exceeds 32 MiB.")
            return archive.read(name)

        container = ET.fromstring(read("META-INF/container.xml"))
        package = next(container.iterfind(".//{*}rootfile"), None)
        if package is None:
            raise ValueError("Missing EPUB package.")
        opf = package.attrib["full-path"]
        root = ET.fromstring(read(opf))
        files = {item.attrib["id"]: item.attrib["href"] for item in root.findall(".//{*}manifest/{*}item")}
        for section, ref in enumerate(root.findall(".//{*}spine/{*}itemref"), 1):
            href = unquote(files[ref.attrib["idref"]].split("#")[0])
            name = posixpath.normpath(posixpath.join(posixpath.dirname(opf), href))
            if not name.lower().endswith((".html", ".xhtml", ".htm")):
                raise ValueError("The EPUB contains a non-text reading section.")
            for line, text in enumerate(html_text(read(name)), 1):
                yield f"section {section}, block {line}", text


def clippings(text, title):
    # Mixed notebooks may contain unrelated books and personal notes. Match only
    # a recognised title at the start of the header and English highlight records.
    for block in re.split(r"(?m)^={8,}\s*$", text):
        lines = block.strip("\ufeff \r\n").splitlines()
        if len(lines) < 3 or "highlight" not in lines[1].casefold():
            continue
        header = re.sub(r"(?:\s*\([^()]*\))+\s*$", "", lines[0])
        label = normal(header).replace(": ", " ")
        if normal(title).startswith("house ") and label.startswith("dune "):
            label = label[5:]
        if label != normal(title).replace(": ", " "):
            continue
        loc = re.search(r"\b(?:location|loc\.?)\s*([\d,]+(?:[-–][\d,]+)?)", lines[1], re.I)
        yield "Kindle " + (loc[1] if loc else "highlight"), " ".join(lines[2:])


def units(path, title):
    if path.stat().st_size > LIMIT:
        raise ValueError("Input exceeds 32 MiB.")
    suffix = path.suffix.casefold()
    if suffix == ".epub":
        yield from epub(path)
        return
    if suffix not in (".txt", ".htm", ".html"):
        raise ValueError("Choose TXT, HTML, or an unencrypted EPUB.")
    raw = path.read_bytes()
    if suffix == ".txt":
        text = decode(raw)
        if path.name.casefold() == "my clippings.txt" or (re.search(r"(?m)^={8,}\s*$", text) and "highlight" in text.casefold()):
            yield from clippings(text, title)
            return
        lines = text.splitlines()
    else:
        lines = html_text(raw)
    for i, line in enumerate(lines, 1):
        if line.strip():
            yield f"{'line' if suffix == '.txt' else 'block'} {i}", line


def matcher(labels):
    # An ellipsis marks a shortened headword in the app. It is not part of the text.
    names = {normal(label.removesuffix("…")): label for label in labels}
    # Independent lookaheads allow a term inside a longer term to match too.
    return [(label, re.compile(r"(?<!\w)" + re.escape(key) + r"(?!\w)"))
            for key, label in names.items()]


def review(path, book, data):
    if not 1 <= book <= len(data["titles"]):
        raise ValueError("Invalid book number.")
    title = data["titles"][book - 1]
    matches = matcher(data["terms"])
    signals = matcher(MARKERS)
    counts, examples, pointers = Counter(), defaultdict(list), []
    words = blocks = 0
    for where, text in units(path, title):
        line = normal(text)
        if not line:
            continue
        blocks += 1
        words += len(line.split())
        flags = [label for label, pattern in signals if pattern.search(line)]
        if flags:
            pointers.append({"at": where, "signals": flags})
        for label, pattern in matches:
            n = len(pattern.findall(line))
            if n:
                counts[label] += n
                if len(examples[label]) < 3:
                    examples[label].append(where)
    if not words:
        raise ValueError("No readable text for this selection. Check the book and export format.")
    # Keep paths, titles from the file, source prose and user notes out of the report.
    return {"book": title, "source": data["sources"][book - 1],
            "confidence": "spelling matches only", "scope": "provided text only", "blocks": blocks, "words": words,
            "review": pointers,
            "terms": {k: {"count": v, "examples": examples[k]} for k, v in sorted(counts.items())}}


def main():
    data = catalogue()
    numbers = range(1, len(data["titles"]) + 1)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, nargs="?")
    parser.add_argument("--book", type=int, choices=numbers)
    parser.add_argument("--out", type=Path, help="New report file, never overwritten")
    args = parser.parse_args()
    if args.file is None:
        from tkinter import Tk, filedialog
        root = Tk()
        root.withdraw()
        selected = filedialog.askopenfilename(title="Select one book or exported notebook",
                                              filetypes=[("Readable books", "*.epub *.txt *.html *.htm")])
        root.destroy()
        if not selected:
            return
        args.file = Path(selected)
    if args.book is None:
        for i, title in enumerate(data["titles"], 1):
            print(i, title)
        args.book = int(input(f"Book number (1-{numbers[-1]}) > "))
        if args.book not in numbers:
            parser.error(f"Choose book 1 through {numbers[-1]}.")
    result = review(args.file, args.book, data)
    output = args.out or Path.cwd() / f"MuadDib-review-{args.book}.json"
    with output.open("x", encoding="utf-8") as file:
        json.dump(result, file, indent=2, ensure_ascii=False)
    print(f"Words checked  {result['words']}")
    print(f"Known terms    {len(result['terms'])}")
    print(f"Review points  {len(result['review'])}")
    print("Saved", output.resolve())


if __name__ == "__main__":
    try:
        main()
    except FileExistsError:
        sys.exit("Report already exists. Rename it or choose a new --out path.")
    except (OSError, ValueError, KeyError, ET.ParseError, zipfile.BadZipFile, RuntimeError) as error:
        sys.exit(f"Review stopped. {error}")
