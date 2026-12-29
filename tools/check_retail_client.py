"""Check the Retail load graph against the same build that the Retail simulator exercises."""

import argparse
import importlib
import sys
from dataclasses import replace
from pathlib import Path

import check_client_load
from forever_sim.fetch import FLAVORS, cache_dir, fetch_ui
from forever_tools import client_calls, toc
from lint_client_calls import ANNOTATIONS, ROOT, core_root


def retail_files(root: Path) -> list[Path]:
    files = set()
    for manifest in toc.toc_files(root):
        for entry in toc.file_lines(manifest.read_text(encoding="utf-8-sig")):
            if toc.allowed(entry.conditions, "retail"):
                files.update(toc.xml_files(manifest.parent / entry.path, root))
        files.add(manifest)
    return sorted(files)


def retail_fonts(ui: Path) -> set[str]:
    """Use the same login XML as check_client_load.generate without rewriting its Forever font list."""
    fonts = set()
    for addon in (ui / "Interface/AddOns").iterdir():
        if addon.is_dir() and not check_client_load._load_on_demand(addon):
            for path in addon.rglob("*.xml"):
                if not path.name.startswith("Glue"):
                    fonts.update(
                        check_client_load.xml_definitions(path.read_text(encoding="utf-8-sig", errors="replace"))
                    )
    return fonts


def check(ui: Path, api: set[str], annotations: Path) -> int:
    if not annotations.is_dir():
        raise SystemExit("Run tools/typecheck.sh first to install the pinned annotations")
    _, environment = client_calls.environment(ROOT, annotations, core=core_root())
    retail = replace(environment, api=frozenset(api))
    files = retail_files(ROOT)
    load_failed = check_client_load.check(files, retail_fonts(ui), ROOT)
    paths = [path for path in files if path.suffix.lower() == ".lua"]
    # The whole-addon check owns optional declarations, including those used only on Forever.
    findings = [
        (path, line, message)
        for path in paths
        for line, message in client_calls.check(client_calls.read_source(path), retail)
    ]
    for path, line, message in findings:
        message = message.replace("Forever client", "Retail client").replace("client_names.txt", "Retail UI")
        print(f"{path}:{line}: {message}")
    if not findings:
        print(f"Retail client calls: {len(paths)} files checked, {len(api)} client names")
    return int(load_failed or bool(findings))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--ui", type=Path, help="read-only Retail wow-ui-source tree")
    source.add_argument("--fetch", action="store_true", help="fetch the pinned UI source in CI")
    parser.add_argument("--annotations", type=Path, default=ANNOTATIONS)
    args = parser.parse_args()

    # Reuse the pinned core's extractor without adding its Forever-only probe dump.
    sys.path.insert(0, str(core_root() / "tools"))
    gen_forever_api = importlib.import_module("gen_forever_api")

    flavor = FLAVORS["retail"]
    cache = flavor.root(cache_dir())
    ui = fetch_ui(cache, False, flavor.revision) if args.fetch else args.ui or cache / "wow-ui-source"
    if (ui / "version.txt").read_text().strip() != flavor.build:
        raise SystemExit(f"Expected Retail build {flavor.build} in {ui}")
    api = gen_forever_api.documented(ui) | gen_forever_api.blizzard(ui)
    return check(ui, api, args.annotations)


if __name__ == "__main__":
    sys.exit(main())
