"""A tag, an older green commit or an incomplete CI run cannot authorize publishing."""

import io
import os
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

from tools import release_check
from tools.forever_tools import release_check as shared


class ReleaseTest(unittest.TestCase):
    def test_optional_project(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            toc = root / "NatterForever.toc"
            toc.write_text("## Title: Natter Forever\n")
            self.assertFalse(release_check.curseforge_enabled(root))
            field = "## X-Curse-Project-ID: "
            toc.write_text(field + "123\n")
            self.assertTrue(release_check.curseforge_enabled(root))
            for value in ("", "0", "-1", "1.2", "12x", "123\n" + field + "123", "123\n" + field + "456"):
                with self.subTest(value=value):
                    toc.write_text(field + value + "\n")
                    with (
                        patch.object(Path, "cwd", return_value=root),
                        patch.object(release_check, "preflight") as check,
                    ):
                        with self.assertRaisesRegex(SystemExit, "X-Curse-Project-ID"):
                            release_check.main([])
                        check.assert_not_called()

    def test_github_only_preflight(self):
        env = {
            "GITHUB_REPOSITORY": "owner/repo",
            "GITHUB_SHA": "abc",
            "GITHUB_REF": "refs/tags/v1.2.3",
            "GITHUB_REF_NAME": "v1.2.3",
        }
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.object(Path, "cwd", return_value=Path(directory)),
            patch.dict(os.environ, env, clear=True),
            redirect_stdout(io.StringIO()),
            patch.object(shared, "store_hold", return_value=None),
            patch.object(shared.subprocess, "check_output", return_value="[]"),
            patch.object(shared, "verified", return_value=True),
            patch.object(shared, "proof_refusal", return_value=None),
            patch.object(shared, "store_file_names") as store,
            patch.object(shared, "github_release_assets", return_value=None) as assets,
        ):
            (Path(directory) / "NatterForever.toc").write_text("## Title: Natter Forever\n")
            release_check.main([])
            store.assert_not_called()
            assets.assert_called_once_with("owner/repo", "v1.2.3")

    def test_exact_completed_main_ci_is_required(self):
        green = {
            "head_sha": "abc",
            "head_branch": "main",
            "path": ".github/workflows/ci.yml",
            "event": "push",
            "status": "completed",
            "conclusion": "success",
        }
        self.assertTrue(release_check.verified([green], "abc"))
        self.assertFalse(release_check.verified([], "abc"))
        for key, wrong in [
            ("head_sha", "old"),
            ("head_branch", "feature"),
            ("path", ".github/workflows/release.yml"),
            ("event", "workflow_dispatch"),
            ("status", "in_progress"),
            ("conclusion", "failure"),
            ("conclusion", "skipped"),
        ]:
            with self.subTest(key=key, wrong=wrong):
                self.assertFalse(release_check.verified([{**green, key: wrong}], "abc"))
