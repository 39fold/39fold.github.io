package main

import "core:encoding/base64"
import "core:fmt"
import "core:math/rand"
import "core:mem/virtual"
import "core:os"
import "core:strings"
import "core:testing"

// Include nested headings, whitespace in classes, and inactive example markup.
FIXTURE :: `<html><head></head><body id="top"><div id="work"></div>
<main><section id="home" class="view"></section><section id="index" class="view"></section>
<section id="topics" class="view"></section><article id="about" class="extra view"></article>
<article id="aihub" class="view"></article><article id="sourcegrove" class="view"></article>
<article id="note-shape-up" class="view"><h3 id="note-shape-up:heading">Heading</h3></article>
<!-- <section id="comment" class="view"></section> -->
<template><section id="template" class="view"></section></template></main>
<footer><summary>Colophon</summary></footer></body></html>`

Mock :: struct {
    t: ^testing.T,
    responses: []string,
    fail_on_call: int,
    calls: [dynamic][]string,
    uploads: [dynamic]string,
}

mock_gh :: proc(args: []string, data: rawptr) -> (string, bool) {
    mock := cast(^Mock)data
    index := len(mock.calls)
    saved := make([]string, len(args))
    copy(saved, args)
    append(&mock.calls, saved)
    if args[0] == "release" && args[1] == "upload" {
        testing.expect_value(mock.t, strings.join(args[:5], " "), "release upload page-counts-v1 --repo example/pages")
        expected, _ := base64.decode(GIF)
        seen := make(map[string]bool)
        for path in args[5:] {
            _, name := os.split_path(path)
            testing.expect(mock.t, !seen[name], "one image per view")
            seen[name] = true
            image, err := os.read_entire_file(path, context.allocator)
            testing.expect_value(mock.t, err, nil)
            testing.expect_value(mock.t, string(image), string(expected))
            append(&mock.uploads, name)
        }
    }
    if index+1 == mock.fail_on_call { return "", false }
    if !testing.expect(mock.t, index < len(mock.responses), "unexpected GitHub command") { return "", false }
    return mock.responses[index], true
}

test_directory :: proc(t: ^testing.T, caller := #caller_location) -> string {
    // Parallel tests start with the same seed. Give each publishing test its
    // own sequence so it cannot recreate another test's just-deleted files.
    rand.reset(t.seed ~ u64(caller.line))
    dir, err := os.make_directory_temp("", "page-count-test-*", context.allocator)
    if err != nil { testing.fail_now(t, "cannot create disposable directory") }
    return dir
}

test_read :: proc(t: ^testing.T, path: string) -> string {
    bytes, err := os.read_entire_file(path, context.allocator)
    testing.expect_value(t, err, nil)
    return string(bytes)
}

@(test)
first_deployment :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    dir := test_directory(t)
    defer os.remove_all(dir)
    path := fmt.aprintf("%s/index.html", dir)
    report := fmt.aprintf("%s/summary", dir)
    testing.expect_value(t, os.write_entire_file(path, string(FIXTURE)), nil)
    mock := Mock{t=t, responses=[]string{"", "", "123", "", ""}}
    testing.expect(t, publish(path, "example/pages", "abc", report, mock_gh, &mock))
    if !testing.expect_value(t, len(mock.calls), 5) { return }
    testing.expect_value(t, strings.join(mock.calls[0], " "),
        `api --paginate repos/example/pages/releases?per_page=100 --jq .[] | select(.tag_name == "page-counts-v1") | .id`)
    create := strings.join(mock.calls[1], " ")
    testing.expect(t, strings.has_prefix(create, "release create page-counts-v1 --repo example/pages --target abc --prerelease --latest=false"))
    testing.expect_value(t, strings.join(mock.calls[2], " "), "api repos/example/pages/releases/tags/page-counts-v1 --jq .id")
    testing.expect(t, strings.contains(strings.join(mock.calls[3], " "), "--paginate repos/example/pages/releases/123/assets?per_page=100"))
    testing.expect_value(t, len(mock.uploads), 8)
    html := test_read(t, path)
    for name in ([]string{"site.gif", "work.gif", "topics.gif", "index.gif", "about.gif", "aihub.gif", "sourcegrove.gif", "note-shape-up.gif"}) {
        testing.expect_value(t, strings.count(html, fmt.aprintf(`/page-counts-v1/%s"`, name)), 1)
    }
    testing.expect(t, !strings.contains(html, "/home.gif"))
    testing.expect(t, !strings.contains(html, "/heading.gif"))
    testing.expect(t, strings.contains(html, "#note-shape-up:is(:target,:has(:target))::after"))
    testing.expect(t, strings.contains(html, "#work:target::after { background-image:"))
    testing.expect(t, !strings.contains(html, "%!"), "CSS contains no formatting errors")
    testing.expect(t, strings.contains(html, `content="no-referrer"`))
    testing.expect(t, strings.contains(html, "GitHub receives your IP address and browser information."))
    testing.expect(t, strings.contains(test_read(t, report), "`sourcegrove` | 0"))
    // Upload files are disposable, even after success.
    testing.expect(t, !os.exists(mock.calls[4][5]))
}

@(test)
existing_assets_are_reused :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    mock := Mock{t=t, responses=[]string{"123", "site.gif\t19\nabout.gif\t2\nnote-shape-up.gif\t7"}}
    counts, ok := prepare("example/pages", "abc", []string{"site", "about", "note-shape-up"}, mock_gh, &mock)
    testing.expect(t, ok)
    testing.expect_value(t, len(mock.calls), 2)
    testing.expect_value(t, len(mock.uploads), 0)
    testing.expect_value(t, counts["site"], 19)
    testing.expect_value(t, counts["about"], 2)
    testing.expect_value(t, counts["note-shape-up"], 7)
    testing.expect_value(t, summary(counts, []string{"about", "note-shape-up"}),
        "### Approximate lifetime opens\n\nSite loads (including direct article links): 19\n\nView | Image requests\n---|---:\n`note-shape-up` | 7\n`about` | 2\n")
}

@(test)
only_missing_assets_are_uploaded :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    mock := Mock{t=t, responses=[]string{"123", "site.gif\t24\nnote-shape-up.gif\t8", ""}}
    counts, ok := prepare("example/pages", "abc", []string{"site", "about", "note-shape-up"}, mock_gh, &mock)
    testing.expect(t, ok)
    testing.expect_value(t, len(mock.calls), 3)
    if testing.expect_value(t, len(mock.uploads), 1) { testing.expect_value(t, mock.uploads[0], "about.gif") }
    testing.expect_value(t, counts["site"], 24)
    testing.expect_value(t, counts["about"], 0)
    testing.expect_value(t, counts["note-shape-up"], 8)
}

@(test)
failures_preserve_the_offline_site :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    dir := test_directory(t)
    defer os.remove_all(dir)
    path := fmt.aprintf("%s/index.html", dir)
    report := fmt.aprintf("%s/summary", dir)
    testing.expect_value(t, os.write_entire_file(path, string(FIXTURE)), nil)
    for failure in 0..<5 {
        mock := Mock{t=t, responses=[]string{"", "", "123", "", ""}, fail_on_call=failure+1}
        testing.expect(t, !publish(path, "example/pages", "abc", report, mock_gh, &mock))
        testing.expect_value(t, test_read(t, path), FIXTURE)
        testing.expect(t, !os.exists(report))
        if len(mock.uploads) > 0 { testing.expect(t, !os.exists(mock.calls[4][5])) }
    }
    // A local summary write failure must also leave the site intact.
    mock := Mock{t=t, responses=[]string{"123", "", ""}}
    testing.expect(t, !publish(path, "example/pages", "abc", dir, mock_gh, &mock))
    testing.expect_value(t, test_read(t, path), FIXTURE)
}

@(test)
invalid_views_and_assets_are_rejected :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    for invalid in ([]string{"<main></main>",
        `<section id="index" class="view"></section><article id="note-a" class="view"></article><section id="bad/id" class="view"></section>`,
        `<section id="index" class="view"></section><article id="note-a" class="view"></article><article id="note-a" class="view"></article>`}) {
        _, valid := view_ids(invalid)
        testing.expect(t, !valid)
    }
    for assets in ([]string{"site.gif\tbad", "site.gif\t-1", "malformed"}) {
        mock := Mock{t=t, responses=[]string{"123", assets}}
        _, ok := prepare("example/pages", "abc", []string{"site"}, mock_gh, &mock)
        testing.expect(t, !ok)
        testing.expect_value(t, len(mock.calls), 2)
    }
    _, ok := counted_html("<body></body>", "example/pages", nil)
    testing.expect(t, !ok)
}
