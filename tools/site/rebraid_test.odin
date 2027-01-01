package main

import "core:encoding/base64"
import "core:encoding/json"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:strings"
import "core:testing"

@(test)
rebraid_published_example :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	dir, err := os.make_directory_temp("", "site-test-*", context.allocator)
	if err != nil {testing.fail_now(t, "cannot create disposable site directory")}
	defer os.remove_all(dir)
	output := concat(dir, "/site")
	build_single(output)
	html := read(concat(output, "/index.html"))
	// Rebuilding must also replace an existing destination successfully.
	build_single(output)
	testing.expect_value(t, read(concat(output, "/index.html")), html)
	marker := `<article id="rebraid"`
	start := strings.index(html, marker)
	if !testing.expect(t, start >= 0, "Rebraid article is published") {return}
	end := strings.index(html[start:], "</article>")
	if !testing.expect(t, end >= 0, "Rebraid article has an end") {return}
	article := html[start:start + end]
	testing.expect(t, strings.contains(article, "<h2>Rebraid</h2>"))
	testing.expect(t, strings.contains(article, `href="https://github.com/39fold/rebraid"`))
	testing.expect(t, !strings.contains(article, `href="#sourcegrove`))
	for id in ([]string{"sourcegrove", "sourcegrove:m100", "sourcegrove:explore-the-wiki", "sourcegrove:inside-sourcegrove"}) {
		testing.expect(t, strings.contains(article, fmt.aprintf(`id="%s"`, id)), id)
	}
	for name in ([]string{"hubble-m100", "hubble-star", "rebraid-library", "rebraid-suggestion", "rebraid-kept", "rebraid-hubble-graph"}) {
		image := read(fmt.aprintf("site/images/%s.png", name))
		embedded := fmt.aprintf(
			`src="data:image/png;base64,%s"`,
			base64.encode(transmute([]byte)image),
		)
		testing.expect_value(t, strings.count(article, embedded), 1)
	}
	testing.expect(t, !strings.contains(article, "data:application/x-tar"))
	testing.expect(t, strings.contains(article, `href="#work"`))
	testing.expect(t, !strings.contains(article, "<!-- HUBBLE"))

	book: Hubble_Notebook
	data := read("content/pages/hubble.json")
	if !testing.expect(t, json.unmarshal(transmute([]byte)data, &book) == nil) {return}
	testing.expect_value(t, len(book.pages), 24)
	testing.expect_value(t, len(book.leads), 24)
	testing.expect_value(t, strings.count(article, `class="wiki-page"`), len(book.pages))
	sources := make(map[string]bool)
	reached := make(map[string]bool)
	reached["The test rig"] = true
	for p in book.pages {
		url := strings.split(p.url, "#")[0]
		sources[url] = true
		dot := fmt.aprintf(
			`href="%s" aria-label="%s" style="--x:%.2f%%;top:%.2f%%"`,
			fragment_href(single_id("/rebraid.html", slug(p.title))),
			escape(p.title),
			p.dot[0],
			p.dot[1],
		)
		testing.expect_value(t, strings.count(article, dot), 1)
		bookmark := fmt.aprintf(`<span id="sourcegrove:%s"></span>`, slug(p.title))
		testing.expect(t, strings.contains(article, bookmark), p.title)
		testing.expect(
			t,
			strings.contains(article, fmt.aprintf(`href="%s"`, escape(p.url))),
			p.title,
		)
		testing.expect(t, strings.contains(article, escape(p.text)), p.title)
		// Start on the test rig and follow the two-way links through the wiki.
		for link in book.leads {
			if reached[link.a] {reached[link.b] = true}
			if reached[link.b] {reached[link.a] = true}
		}
	}
	testing.expect_value(t, len(sources), 9)
	for p in book.pages {testing.expect(t, reached[p.title], p.title)}
	for link in book.leads {
		testing.expect(t, link.a != link.b && link.note != "")
		// Each endpoint has its own paragraph. The same note can also appear in image alt text.
		paragraph := fmt.aprintf("<p>%s</p>", escape(link.note))
		testing.expect_value(t, strings.count(article, paragraph), 2)
	}
}
