# 39fold

[Software projects and engineering notes on running AI in-house](https://39fold.github.io/).

## Build and check

Run from the repository root with Odin `dev-2026-11`, the version pinned in CI.

```sh
odin test tools/site
odin test tools/page_counts
odin run tools/site -- audit
odin run tools/site -- build
```

Open `_site/index.html` directly. It embeds the styles and local images and
works offline without JavaScript. The build checks IDs, fragment links and
images before replacing `_site/`. Run `odin run tools/site -- verify` to recheck
an existing build.

## Write and link

- Add posts to `content/posts/YYYY-MM-DD-slug.md`. Set `layout: post`, title,
  matching date and tags in the front matter. Use `draft: true` to hide a post.
- Edit standalone pages in `content/pages/` and templates, styles and images in
  `site/`. The [Odin parser](tools/ssg/) accepts raw HTML. Use trusted content.
- Write internal links as `/posts/slug.html#heading` or `/about.html`. The
  [generator](tools/site/) rewrites them to fragments. Share the resulting URLs,
  such as `/#note-shape-up` and `/#about`. Old HTML paths return 404.

## Deployment and page counts

[GitHub Actions](.github/workflows/pages.yml) checks pull requests and publishes
`main` to GitHub Pages with `robots.txt`. Only the published copy uses CSS to
request `site.gif` and a separate image for the selected view. A direct article
visit counts towards both. Deployment continues if the
[counter](tools/page_counts/) fails.

See **Deploy site** for lifetime totals at deployment or `download_count` in the
[release data](https://api.github.com/repos/39fold/39fold.github.io/releases/tags/page-counts-v1)
for current totals. Keep the release assets intact. Replacing an image resets
its count.

Counts measure requests. Caches and blockers can hide visits, while reloads,
bots and downloads can inflate them. GitHub receives normal request metadata.
The site sets no cookies or visitor IDs.

## Credits and licence

Original writing is [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Credit 39fold, link to the source and licence, and note changes. Images and
third-party material are excluded.

Original site code is [MIT licensed](LICENSE). This excludes the renderer and
margin-note code adapted from
[Ginger Bill’s Odin generator](https://github.com/gingerBill/gingerBill.org/tree/994f56923f9a3a0c86d8db1f0c119706eb1b47f8/generator).
That revision has no repository licence file.
