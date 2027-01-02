package main

import "core:encoding/base64"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:strings"
import "core:testing"
import "core:time"

FIXTURE ::
	`<body id="top"><main>
<section id="work"></section><article id="about" class="view"></article>
<!-- <article id="note-comment" class="view"></article> -->
<template><article id="note-example" class="view"></article></template>
<article id="note-first" class="view"><h3 id="note-first:heading">Heading</h3></article>
<article id="note-TIL-second" class="view"></article></main>` +
	#load("../../site/colophon.html", string) +
	"</body>"
ASSETS :: "site.gif\t1234567\nabout.gif\t90\nnote-first.gif\t5\nnote-old.gif\t93\n"

@(test)
site_and_post_counts :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	counts, ok := asset_counts(ASSETS)
	testing.expect(t, ok)
	notes, valid := published_notes(FIXTURE)
	testing.expect(t, valid)
	if !testing.expect_value(t, len(notes), 2) {return}
	testing.expect_value(t, notes[0], "note-first")
	testing.expect_value(t, notes[1], "note-TIL-second")
	page, rendered := counted_html(FIXTURE, "example/pages.github.io", counts["site.gif"], notes)
	testing.expect(t, rendered)
	testing.expect(t, !strings.contains(page, "%!"), "no formatting errors in counter CSS")
	testing.expect(t, strings.contains(page, `body::after { content:""; background-image:url("`))
	testing.expect(t, strings.contains(page, "<p>About 1,234,567 visits as of "))
	testing.expect_value(
		t,
		strings.count(
			page,
			"https://github.com/example/pages.github.io/releases/download/page-counts-v1/",
		),
		3,
	)
	testing.expect_value(t, strings.count(page, "/site.gif"), 1)
	for note in notes {
		testing.expect_value(t, strings.count(page, fmt.aprintf("/%s.gif", note)), 1)
		selector := strings.concatenate({"#", note, ":is(:target,:has(:target))::after { "})
		testing.expect(t, strings.contains(page, selector))
	}
	testing.expect(t, strings.contains(page, `content="no-referrer"`))
	testing.expect(t, !strings.contains(page, VISITS))
	_, repeated := counted_html(page, "example/pages", 0, notes)
	testing.expect(t, !repeated)
}

@(test)
estimates :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	testing.expect_value(t, estimate(1, time.Time{}), "About 1 visit as of 1 January 1970")
	testing.expect(t, strings.contains(estimate(0, time.Time{}), "About 0 visits"))
}

@(test)
invalid_inputs :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	for tsv in ([]string{"site.gif\t-1", "site.gif\t", "bad", "site.gif\t1\nsite.gif\t2", "site.gif\t18446744073709551616"}) {
		_, ok := asset_counts(tsv)
		testing.expect(t, !ok, tsv)
	}
	for source in ([]string{"", FIXTURE + FIXTURE, FIXTURE + `<article id="note-bad/id"></article>`}) {
		_, ok := published_notes(source)
		testing.expect(t, !ok)
	}
	for source in ([]string{"", FIXTURE + FIXTURE, strings.trim_prefix(FIXTURE, BODY)}) {
		_, ok := counted_html(source, "example/pages", 10, nil)
		testing.expect(t, !ok)
	}
	_, ok := counted_html(FIXTURE, `example/pages" injected="`, 10, nil)
	testing.expect(t, !ok)
}

@(test)
stage_only_missing_images :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	dir, err := os.make_directory_temp("", "page-count-test-*", context.allocator)
	if err != nil {testing.fail_now(t, "cannot create disposable directory")}
	defer os.remove_all(dir)
	path := fmt.aprintf("%s/index.html", dir)
	testing.expect(t, !stage(dir, FIXTURE, "example/pages", "malformed"))
	testing.expect(t, !os.exists(path))
	testing.expect(t, stage(dir, FIXTURE, "example/pages", ASSETS))
	testing.expect(t, os.exists(path))
	testing.expect(t, !os.exists(fmt.aprintf("%s/report.md", dir)))
	for name in ([]string{"site", "note-first", "note-old", "work", "about", "note-example", "note-comment"}) {
		testing.expect(t, !os.exists(fmt.aprintf("%s/%s.gif", dir, name)))
	}
	image, read_err := os.read_entire_file(
		fmt.aprintf("%s/note-TIL-second.gif", dir),
		context.allocator,
	)
	testing.expect_value(t, read_err, nil)
	testing.expect_value(t, base64.encode(image), GIF)
	testing.expect(t, stage(dir, FIXTURE, "example/pages", ""))
	site, site_err := os.read_entire_file(fmt.aprintf("%s/site.gif", dir), context.allocator)
	testing.expect_value(t, site_err, nil)
	testing.expect_value(t, base64.encode(site), GIF)
}
