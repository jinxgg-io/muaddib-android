"""Use synthetic materials only. The repository never needs a copy of a novel."""
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

from book_review import catalogue, review


class Books(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.data = catalogue()

    def scan(self, name, text, n=1, encoding="utf-8"):
        path = self.root / name
        path.write_text(text, encoding=encoding)
        return review(path, n, self.data)

    def test_book_list(self):
        self.assertEqual(len(set(self.data["titles"])), 27)
        self.assertEqual(len(set(self.data["terms"])), 193)

    def test_expanded(self):
        fixture = ("Dune (Frank Herbert)\n- Your Highlight on Location 8\n\nSietch\n==========\n"
                   "Dune: House Atreides (Brian Herbert)\n- Your Highlight on Location 1\n\nMelange\n")
        scan = self.scan("My Clippings.txt", fixture, n=13)
        self.assertEqual(list(scan["terms"]), ["Melange"])
        self.assertEqual(scan["source"], "Expanded · Novel")
        self.assertEqual(scan["confidence"], "spelling matches only")
        self.assertEqual(list(self.scan("My Clippings.txt", fixture)["terms"]), ["Sietch"])
        self.assertEqual(self.scan("volume.txt", "Melange", 27)["source"], "Expanded · Reference")
        with self.assertRaises(ValueError):
            self.scan("volume.txt", "Melange", 28)

    def test_shortened_headwords(self):
        found = self.scan("sample.txt", "Trada cik example. Trada cikx. L’ii ani sample.")
        self.assertEqual(found["terms"]["Trada cik…"]["count"], 1)
        self.assertIn("L’ii ani…", found["terms"])

    def test_matching(self):
        result = self.scan("sample.txt", "Melange, MELANGE! Muad'dib and Shai‑Hulud.\n"
                           "Naibish xNaib and an old hunting tongue.", encoding="utf-16")
        self.assertEqual(result["terms"]["Melange"]["count"], 2)
        self.assertIn("Muad’Dib", result["terms"])
        self.assertIn("Shai-Hulud", result["terms"])
        self.assertNotIn("Naib", result["terms"])
        self.assertIn("hunting tongue", result["review"][0]["signals"])
        self.assertEqual(result["review"][0]["at"], "line 2")

    def test_mixed_clippings(self):
        highlights = ("Dune Messiah (Herbert, Frank)\n- Your Highlight on Location 42\n\nQizarate\n==========\n"
                      "Dune (Book 1) (Frank Herbert)\n- Your Highlight at location 85-86\n\nSietch secret\n==========\n"
                      "Dune (Herbert, Frank)\n- Your Note on Location 12\n\nChakobsa\n==========\n")
        result = self.scan("My Clippings.txt", highlights)
        self.assertEqual(result["terms"], {"Sietch": {"count": 1, "examples": ["Kindle 85-86"]}})
        self.assertNotIn("secret", json.dumps(result))
        self.assertFalse(result["review"])
        with self.assertRaises(ValueError):
            self.scan("My Clippings.txt", highlights, n=4)

    def test_html(self):
        result = self.scan("notebook.html", "<head><title>Ulot</title></head><script>Mentat</script>"
                           "<p>Chakobsa <i>Ghanima</i> someone@example.test</p>", 3)
        self.assertEqual(list(result["terms"]), ["Ghanima"])
        self.assertEqual(result["review"][0]["signals"], ["Chakobsa"])
        self.assertNotIn("example.test", json.dumps(result))
        self.assertNotIn("notebook.html", json.dumps(result))

    def test_epub_reading_order(self):
        path = self.root / "sample.epub"
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr("META-INF/container.xml", '<container xmlns="urn:container"><rootfiles>'
                             '<rootfile full-path="Book/content.opf"/></rootfiles></container>')
            archive.writestr("Book/content.opf", '<package xmlns="urn:opf"><manifest>'
                             '<item id="a" href="a.xhtml"/><item id="b" href="b%202.xhtml"/></manifest>'
                             '<spine><itemref idref="b"/><itemref idref="a"/></spine></package>')
            archive.writestr("Book/a.xhtml", "<p>Fremen tongue</p>")
            archive.writestr("Book/b 2.xhtml", "<p>Ulot</p>")
            archive.writestr("Book/unused.xhtml", "<p>Melange</p>")
        result = review(path, 4, self.data)
        self.assertEqual(result["terms"], {"Ulot": {"count": 1, "examples": ["section 1, block 1"]}})
        self.assertEqual(result["review"][0]["at"], "section 2, block 1")
        with zipfile.ZipFile(path, "a") as archive:
            archive.writestr("META-INF/encryption.xml", "<encryption/>")
        with self.assertRaisesRegex(ValueError, "encrypted"):
            review(path, 4, self.data)

    def test_fail_closed(self):
        for name in ("sample.azw", "sample.mobi", "sample.kfx", "sample.txt"):
            with self.assertRaises(ValueError):
                self.scan(name, "")


if __name__ == "__main__":
    unittest.main()
