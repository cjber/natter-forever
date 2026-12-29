"""Publish only a commit that passed the repository's complete CI workflow on main."""

import re
from pathlib import Path

try:
    from tools.forever_tools.release_check import curseforge_projects, verified
    from tools.forever_tools.release_check import main as preflight
except ModuleNotFoundError:
    from forever_tools.release_check import curseforge_projects, verified
    from forever_tools.release_check import main as preflight

__all__ = ["curseforge_enabled", "main", "verified"]


def curseforge_enabled(root: Path) -> bool:
    """The shared preflight skips empty fields and combines duplicates. Check the declarations too."""
    fields = [
        line
        for toc in root.glob("*.toc")
        for line in toc.read_text(encoding="utf-8-sig").splitlines()
        if re.match(r"\s*##\s*X-Curse-Project-ID\b", line, re.IGNORECASE)
    ]
    if not fields:
        return False
    projects = curseforge_projects(root)
    if len(fields) != 1 or len(projects) != 1 or not re.fullmatch(r"[0-9]+", projects[0]) or not int(projects[0]):
        raise SystemExit("Use one positive numeric X-Curse-Project-ID or omit the field for a GitHub-only release.")
    return True


def main(argv: list[str] | None = None) -> None:
    curseforge_enabled(Path.cwd())
    preflight(argv)


if __name__ == "__main__":
    main()
