"""Exercise deployment on a disposable copy, without requesting GitHub assets."""
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools import page_counts


class PageCounts(unittest.TestCase):
    def setUp(self):
        self.original = Path("_site/index.html").read_text()
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(tmp.name)
        self.site = Path("_site/index.html")
        self.site.parent.mkdir()
        self.site.write_text(self.original)
        env = patch.dict(os.environ, GITHUB_REPOSITORY="example/pages", GITHUB_SHA="abc",
                         GITHUB_STEP_SUMMARY="summary")
        env.start()
        self.addCleanup(env.stop)

    def test_first_deployment_creates_prerelease_and_one_image_per_view(self):
        with patch.object(page_counts, "gh", side_effect=["", "", "123", "", ""]) as gh:
            page_counts.main()
        lookup, create, release, assets, upload = [c.args for c in gh.call_args_list]
        self.assertIn("--paginate", lookup)
        self.assertEqual(create[:3], ("release", "create", page_counts.TAG))
        self.assertIn("--prerelease", create)
        self.assertIn("--latest=false", create)
        self.assertEqual(create[create.index("--target") + 1], "abc")
        self.assertIn(f"repos/example/pages/releases/tags/{page_counts.TAG}", release)
        self.assertIn("repos/example/pages/releases/123/assets?per_page=100", assets)
        self.assertEqual(upload[:3], ("release", "upload", page_counts.TAG))
        images = [Path(name).name for name in upload[5:]]
        self.assertEqual(len(images), len(set(images)))
        self.assertEqual(len(images), self.original.count('<article id="') + 4)
        self.assertTrue({"site.gif", "work.gif", "topics.gif", "index.gif",
                         "aihub.gif", "about.gif", "note-shape-up.gif"} <= set(images))
        self.assertNotIn("home.gif", images)
        html = self.site.read_text()
        for image in images:
            self.assertEqual(html.count(f"/{page_counts.TAG}/{image}\""), 1)

    def test_existing_assets_are_reused_without_uploading(self):
        with patch.object(page_counts, "gh", side_effect=["123", "site.gif\t19\nabout.gif\t2\nnote-shape-up.gif\t7"]) as gh:
            counts = page_counts.prepare("example/pages", ["site", "about", "note-shape-up"])
        self.assertEqual(gh.call_count, 2)
        self.assertEqual(counts, {"site": 19, "about": 2, "note-shape-up": 7})

    def test_only_add_missing_images(self):
        def fake_gh(*args):
            if args[0] == "api":
                if "/assets?" in args[2]:
                    return "site.gif\t24\nnote-shape-up.gif\t8"
                return "123"
            self.assertEqual(args[:2], ("release", "upload"))
            names = {Path(filename).name for filename in args[5:]}
            self.assertIn("about.gif", names)
            self.assertNotIn("site.gif", names)
            self.assertNotIn("note-shape-up.gif", names)
            self.assertNotIn("--clobber", args)
            for filename in args[5:]:
                self.assertEqual(Path(filename).read_bytes(), page_counts.GIF)

        with patch.object(page_counts, "gh", side_effect=fake_gh):
            page_counts.main()
        html = self.site.read_text()
        self.assertNotIn("/page-counts-v1/", self.original)
        self.assertEqual(html.count("/page-counts-v1/site.gif"), 1)
        self.assertIn("#note-shape-up:is(:target,:has(:target))::after", html)
        self.assertIn('content="no-referrer"', html)
        self.assertIn("`note-shape-up` | 8", Path("summary").read_text())

    def test_github_failure_keeps_offline_copy(self):
        with patch.object(page_counts, "gh", side_effect=OSError), self.assertRaises(OSError):
            page_counts.main()
        self.assertEqual(self.site.read_text(), self.original)
