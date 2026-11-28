"""Regression for the category helper copied from exchange-mirror's sync_policy."""

import ast
from pathlib import Path
import unittest

from ics_outlook import parse_categories

ROOT = Path(__file__).resolve().parents[2]
MIRROR_MODULES = {"mirror", "tray", "config", "sync_policy"}


class ParseCategoriesTest(unittest.TestCase):
    def test_complete_names_are_kept_and_trimmed(self):
        self.assertEqual(parse_categories(" Work ;Do Not Sync; Secret ", ";"),
                         ["Work", "Do Not Sync", "Secret"])

    def test_regional_separator_is_respected(self):
        self.assertEqual(parse_categories("A, B;C", ";"), ["A, B", "C"])
        self.assertEqual(parse_categories("A, B;C", ","), ["A", "B;C"])

    def test_empty_values_yield_no_names(self):
        for value in (None, "", " ", ";;", " ; "):
            self.assertEqual(parse_categories(value, ";"), [])

    def test_empty_separator_is_rejected(self):
        with self.assertRaises(ValueError):
            parse_categories("A", "")


class StandaloneImportTest(unittest.TestCase):
    def test_no_module_imports_exchange_mirror_code(self):
        files = [*ROOT.glob("*.py"), *(ROOT / "tests").rglob("*.py")]
        self.assertTrue(files)
        for path in files:
            tree = ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
            for node in ast.walk(tree):
                if isinstance(node, ast.Import):
                    names = {alias.name.split(".")[0] for alias in node.names}
                elif isinstance(node, ast.ImportFrom) and node.module and not node.level:
                    names = {node.module.split(".")[0]}
                else:
                    continue
                with self.subTest(path=path.name, line=node.lineno):
                    self.assertFalse(names & MIRROR_MODULES)


if __name__ == "__main__":
    unittest.main()
