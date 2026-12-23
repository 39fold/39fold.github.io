# 39fold

[39fold](https://39fold.github.io/) is a portfolio of lightweight software and
engineering notes on running AI in-house. An [Odin generator](tools/site/)
builds the entire site into one HTML file with embedded styles and images.
Reading and navigation work offline without JavaScript. An optional theme
selector remembers Light or Dark locally. System clears the override.

## Build and check

Run from the repository root with [Odin](https://odin-lang.org/docs/)
`dev-2026-11`, the release pinned in CI.

```sh
odin test tools/site
odin test tools/page_counts
odin run tools/site -- audit
odin run tools/site -- build
odin run tools/site -- verify
```

Open `_site/index.html` directly. The build checks IDs, links and images
before replacing `_site/`. The last command rechecks the generated file.

## Edit the site

| Change | Source |
| --- | --- |
| Selected work and featured notes | [site/home.html](site/home.html) |
| Navigation, theme and styles | [site/single.html](site/single.html), [single.css](site/single.css), [home.css](site/home.css) |
| Standalone pages | [content/pages/](content/pages/) and `STANDALONE_PAGES` in [main.odin](tools/site/main.odin) |
| Sourcegrove’s Hubble notes, connections and graph positions | [hubble.json](content/pages/hubble.json) |

Add posts under `content/posts/YYYY-MM-DD-slug.md`. Include `layout: post`,
a title, the matching date and a list of tags in the front matter. Use
`draft: true` to hide a post. The [Markdown parser](tools/ssg/) accepts raw
HTML, so use trusted content. Check [the allowlist](.gitignore) for new files.

Write internal links as `/posts/slug.html#heading` or `/about.html`. The build
converts them to fragments. Share links such as [Shape Up](https://39fold.github.io/#note-shape-up).
Keep slugs stable to preserve links and article counts.

## Deployment and visit estimates

[GitHub Actions](.github/workflows/pages.yml) checks pull requests and
publishes `main` to GitHub Pages. The homepage colophon shows estimated
visits at deployment. The **Deploy site** summary ranks article opens.

Only the published copy requests counter images. A direct article link can
request both `site.gif` and `note-<slug>.gif`. Headings share the article
counter. Requests include repeat visits and bots, while caches and blockers
can hide visits. The [counter](tools/page_counts/) assigns no visitor IDs.

Keep the [page-counts-v1 release](https://github.com/39fold/39fold.github.io/releases/tag/page-counts-v1)
and its assets intact. Deployment uploads only missing images and falls back
to the verified offline file if counting fails.

After building on Linux, run `odin test tools/page_counts -define:TEST_CHROME=true`
to check both versions with HTTP requests intercepted locally. Set `CHROME`
to a browser executable, put Chrome or Chromium on `PATH`, or unpack Headless
Shell at `.tools/chrome-headless-shell-linux64/chrome-headless-shell`.

## Credits and licence

Original writing is [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Credit 39fold, link to the source and licence, and note changes. Images and
third-party material are excluded.

Original site code is [MIT licensed](LICENSE). This excludes the renderer and
margin-note code adapted from
[Ginger Bill’s Odin generator](https://github.com/gingerBill/gingerBill.org/tree/994f56923f9a3a0c86d8db1f0c119706eb1b47f8/generator).
That revision has no repository licence file.
