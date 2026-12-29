"""What counts as a phrase, and which UI calls with literal text the check rejects."""

import tempfile
import unittest
from pathlib import Path

from tools.phrases import PACKAGER_KEYWORD, encode, layout, render, scan, toc_paths

PATH = Path("Example.lua")


def phrases(source: str) -> set[str]:
    return scan(PATH, source)[0]


def findings(source: str) -> list[int]:
    return [finding.line for finding in scan(PATH, source)[1]]


class PhrasesTest(unittest.TestCase):
    def test_phrases(self):
        self.assertEqual(phrases('f(L["Open"], L["a " .. "b"], L[key])'), {"Open", "a b"})
        source = """ns.Feature({
            key = "x", category = "Maps", name = "Show " .. 'it', tooltip = L["Built"]:format(1),
            options = { { "strip", "A strip" }, { "none", "Nothing" } },
            conflicts = { { addon = "Other", title = "Other Addon" } },
        })
        ns.ClickMode({ feature = "x", label = "Mark", tooltip = "Click items." })"""
        self.assertEqual(phrases(source), {"Maps", "Show it", "Built", "A strip", "Nothing", "Mark", "Click items."})
        self.assertEqual(phrases('f(L["say \\"hi\\"\\n"])'), {'say "hi"\n'})

    def test_a_shared_files_phrase_helper_is_found(self):
        source = (
            "local function phrase(key, ...)\n"
            "\treturn string.format((ns.L or {})[key] or key, ...)\n"
            "end\n"
            'text = phrase("%s is out of date. Update it to fix this.", name)\n'
        )
        self.assertEqual(phrases(source), {"%s is out of date. Update it to fix this."})

    def test_declared_text_must_be_literal(self):
        self.assertEqual(findings('ns.Feature({ key = "x", name = NAME })'), [1])
        self.assertEqual(findings('ns.Feature({ key = "x", name = "A" .. suffix })'), [1])

    def test_sinks(self):
        rejected = [
            'label:SetText("Future Spells")',
            'ns.Print(("Sold %d stacks."):format(n))',
            'root:CreateButton("Equip " .. name)',
            'GameTooltip_AddNormalLine(tooltip, "Hint")',
            'Label(dialog, "Scale", "GameFontHighlight", 1, 2)',
        ]
        for source in rejected:
            with self.subTest(source=source):
                self.assertEqual(findings(source), [1])
        allowed = [
            'label:SetText(L["Future Spells"])',
            'ns.Print(L["Sold %d stacks."]:format(n))',
            'text:SetFormattedText("%s / %s", a, b)',
            'tooltip:AddLine(" ")',
            'label:SetText(value .. "%")',
            'text:SetText(mark.kind == "fishing" and ICON or name)',
            'root:CreateCheckbox(Coloured({ kind = "group", name = name }), f)',
            'line:SetText("|cffffd200" .. name .. "|r")',
            "button:SetText(CLOSE)",
        ]
        for source in allowed:
            with self.subTest(source=source):
                self.assertEqual(findings(source), [])

    def test_render(self):
        self.assertEqual(encode('a "b"\\'), '"a \\"b\\"\\\\"')
        template = render(["B", "a"])
        self.assertTrue(template.endswith('local L = ns.L\n\nL["B"] = "B"\nL["a"] = "a"\n'))
        self.assertIn('if GetLocale() ~= "deDE" then', template)

    def test_both_client_files_are_scanned(self):
        paths = toc_paths()
        self.assertIn(Path("Core/Retail.lua"), paths)
        self.assertIn(Path("Core/Forever.lua"), paths)

    def test_layout(self):
        with tempfile.TemporaryDirectory() as root:
            Path(root, "NatterForever.toc").write_text("## Interface: 16001\nOld.lua\n")
            keyword = Path(root, "Old.lua")
            keyword.write_text("--" + PACKAGER_KEYWORD + '(locale="deDE")@\n')
            tracked = ["Locales/enUS.lua", "Locales/deDE.lua", "Old.lua"]
            messages = [finding.message for finding in layout([Path("Locales/enUS.lua")], tracked, Path(root))]
        self.assertEqual(len(messages), 2)
        self.assertIn("NatterForever.toc", messages[0])
        self.assertIn("fails the release", messages[1])

    def test_keyword_follows_packager_selection_and_text_filters(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / ".pkgmeta").write_text("package-as: Example\nignore:\n  - tools\nplain-copy:\n  - Raw.lua\n")
            (root / "tools").mkdir()
            names = [
                "Runtime.lua",
                "Raw.lua",
                "tools/check.lua",
                "checker.py",
                "asset.png",
                "README.md",
                "notes.txt",
                "Panel.xml",
                "Other.toc",
                "Example.toc",
            ]
            for name in names:
                (root / name).write_text(
                    ("## Interface: 16001, 120107\n" if name == "Example.toc" else "") + PACKAGER_KEYWORD
                )
            found = layout([], names, root)
            self.assertEqual([finding.path.as_posix() for finding in found], ["Runtime.lua", "Example.toc"])


if __name__ == "__main__":
    unittest.main()
