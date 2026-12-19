# 39fold

Selected software projects and engineering notes on running AI in-house.

[Visit the site](https://39fold.github.io)

Odin builds one self-contained `_site/index.html`. Open it directly or copy it
to another machine. The stylesheet, illustrations, favicon and local PNGs are
embedded. The local file uses no JavaScript or network requests. Remote
diagrams link to their original sources.

## Build and check

Use Odin `dev-2026-11` as in CI. On Ubuntu or Pop!_OS, install the Markdown
parser and its extensions.

```sh
sudo apt install libcmark-gfm-dev libcmark-gfm-extensions-dev
odin test tools/site
odin run tools/site -- audit
odin run tools/site -- build
```

The generator uses cmark-gfm for Markdown, including tables, footnotes,
task lists and strikethrough. Only the build machine needs these libraries.
The build verifies article IDs, fragment links and image sources before
replacing `_site/`. Run `odin run tools/site -- verify` to recheck the output.
The existing `single` command writes the same file to `.build/single/index.html`.

## Navigation and writing

Use `/#work`, `/#about`, `/#aihub`, `/#topics` and `/#index`
to share a view. An article such as Shape Up is at `/#note-shape-up`.
Dated and topic indexes replace the search page. Browser Find searches the
visible view. Browsers without CSS `:has()` show the whole document.

Write posts in `content/posts/YYYY-MM-DD-slug.md` with `layout: post`, a title,
a matching date and tags in the front matter. Set `draft: true` to exclude a
post. Keep writing internal Markdown links as `/posts/slug.html#heading` or
`/about.html`. The generator rewrites them to document fragments.

- `content/pages/` holds About and Resources.
- `site/` holds the HTML templates, CSS, favicon and images.
- `tools/site/` reads the content, generates the document and checks it.
- `tools/ssg/` renders Markdown and margin notes.

## Deployment

[GitHub Actions](.github/workflows/pages.yml) builds and checks pull requests.
On `main`, it publishes the verified artifact to GitHub Pages. The site has
one HTML entry point. Old links to individual HTML files will return a 404.
The workflow also copies the existing `robots.txt` for crawlers.

## Approximate page opens

The deployment job adds CSS only to the published copy. A browser requests
`site.gif` for the document and a separate image for the selected note or
section. Headings and footnotes share their article's image. Local builds and
pull requests skip counting. If setup fails, the original site still deploys.

The **Deploy site** run summary ranks lifetime image requests at deployment
time. For current totals, look at the `download_count` fields in the
[GitHub release data](https://api.github.com/repos/39fold/39fold.github.io/releases/tags/page-counts-v1).
Keep the `page-counts-v1` prerelease and its assets intact. Replacing an image
resets its count and downloading one can increase it.

These are rough popularity signals. Caching and blockers can miss opens.
Reloads, bots and manual downloads can inflate totals. Direct article visits
contribute to both the site and article counts. The site sets no cookies or
visitor IDs. GitHub receives normal image requests, including network and
browser information. Counts cannot distinguish people or track outbound clicks.

## Credits

The HTML renderer and margin-note layout adapt
[Ginger Bill's Odin site generator](https://github.com/gingerBill/gingerBill.org/tree/994f56923f9a3a0c86d8db1f0c119706eb1b47f8/generator).
[cmark-gfm](https://github.com/github/cmark-gfm/blob/master/COPYING) retains
its upstream licence.

## License

Original writing by 39fold in posts and pages is
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit 39fold with
source and license links, and note changes. Images and third-party material are
excluded. Original site code is [MIT licensed](LICENSE). The adapted generator
code credited above is excluded from that license; its source revision includes
no repository license file.
