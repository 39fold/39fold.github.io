package main

import "core:encoding/base64"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "../html"

TAG :: "page-counts-v1"
GIF :: "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"
GH :: proc(args: []string, data: rawptr) -> (string, bool)
Counts :: map[string]i64

gh :: proc(args: []string, _: rawptr) -> (string, bool) {
    command := make([dynamic]string)
    append(&command, "gh")
    append(&command, ..args)
    state, stdout, stderr, err := os.process_exec({command=command[:]}, context.allocator)
    if err != nil || state.exit_code != 0 {
        fmt.eprintf("gh failed: %v %s\n", err, string(stderr))
        return "", false
    }
    return strings.trim_space(string(stdout)), true
}

view_ids :: proc(source: string) -> ([]string, bool) {
    scanner := html.HTML_Scanner{source=source}
    defer delete(scanner.elements)
    ids := make([dynamic]string)
    seen := make(map[string]bool)
    has_note := false
    for {
        token, ok := html.html_next(&scanner)
        if !ok { break }
        if token.name == "" || token.closing { continue }
        id, _ := html.html_attribute(token, "id")
        class, _ := html.html_attribute(token, "class")
        view := id == "work"
        for word in strings.fields(class) { view ||= word == "view" }
        if !view { continue }
        if len(id) == 0 || !html.html_letter(id[0]) { return nil, false }
        for c in transmute([]byte)id {
            if !html.html_letter(c) && !(c >= '0' && c <= '9') && c != '_' && c != '-' { return nil, false }
        }
        if id == "home" { continue }
        if seen[id] { return nil, false }
        seen[id] = true
        has_note ||= strings.has_prefix(id, "note-")
        append(&ids, id)
    }
    return ids[:], seen["index"] && has_note
}

counted_html :: proc(source, repo: string, views: []string) -> (string, bool) {
    if strings.count(source, `<body id="top">`) != 1 || strings.count(source, "<summary>Colophon</summary>") != 1 {
        return "", false
    }
    root := fmt.aprintf("https://github.com/%s/releases/download/%s", repo, TAG)
    b := strings.builder_make()
    strings.write_string(&b, "<meta name=\"referrer\" content=\"no-referrer\">\n<style>@media screen {\n")
    strings.write_string(&b, `body::after, #work:target::after, main > .view:is(:target,:has(:target))::after { content:""; position:fixed; inset:0 auto auto 0; width:1px; height:1px; pointer-events:none }`)
    strings.write_string(&b, "\nbody::after { background-image:url(\"")
    fmt.sbprintf(&b, "%s/site.gif", root)
    strings.write_string(&b, "\") }\n@supports selector(:has(*)) {\n")
    for id in views {
        target := ":target" if id == "work" else ":is(:target,:has(:target))"
        fmt.sbprintf(&b, "#%s%s::after", id, target)
        strings.write_string(&b, " { background-image:url(\"")
        fmt.sbprintf(&b, "%s/%s.gif", root, id)
        strings.write_string(&b, "\") }\n")
    }
    strings.write_string(&b, "} }\n</style>\n<body id=\"top\">")
    result, _ := strings.replace_all(source, `<body id="top">`, strings.to_string(b))
    result, _ = strings.replace_all(result, "<summary>Colophon</summary>",
        "<summary>Colophon</summary><p>This site estimates visits from GitHub image requests. " +
        "GitHub receives your IP address and browser information. I see aggregate download counts.</p>")
    return result, true
}

prepare :: proc(repo, sha: string, keys: []string, run: GH = gh, data: rawptr = nil) -> (Counts, bool) {
    api := fmt.aprintf("repos/%s/releases", repo)
    release, ok := run([]string{"api", "--paginate", fmt.aprintf("%s?per_page=100", api), "--jq",
        fmt.aprintf(`.[] | select(.tag_name == "%s") | .id`, TAG)}, data)
    if !ok { return nil, false }
    if release == "" {
        _, created := run([]string{"release", "create", TAG, "--repo", repo, "--target", sha,
            "--prerelease", "--latest=false", "--title", "Approximate page opens", "--notes",
            "One transparent image per view. Downloading or replacing these files changes the totals."}, data)
        if !created { return nil, false }
        release, ok = run([]string{"api", fmt.aprintf("%s/tags/%s", api, TAG), "--jq", ".id"}, data)
        if !ok || release == "" { return nil, false }
    }
    assets, listed := run([]string{"api", "--paginate", fmt.aprintf("%s/%s/assets?per_page=100", api, release), "--jq",
        `.[] | select(.state == "uploaded") | [.name,.download_count] | @tsv`}, data)
    if !listed { return nil, false }
    existing := make(Counts)
    for line in strings.split_lines(assets) {
        if line == "" { continue }
        fields := strings.split(line, "\t")
        if len(fields) != 2 { return nil, false }
        count, parsed := strconv.parse_i64(fields[1])
        if !parsed || count < 0 { return nil, false }
        existing[fields[0]] = count
    }
    tmp, err := os.make_directory_temp("", "page-counts-*", context.allocator)
    if err != nil { return nil, false }
    defer os.remove_all(tmp)
    image, decode_err := base64.decode(GIF)
    if decode_err != nil { return nil, false }
    upload := make([dynamic]string)
    append(&upload, "release", "upload", TAG, "--repo", repo)
    counts := make(Counts)
    for key in keys {
        filename := fmt.aprintf("%s.gif", key)
        count, exists := existing[filename]
        counts[key] = count
        if exists { continue }
        path := fmt.aprintf("%s/%s", tmp, filename)
        if os.write_entire_file(path, image) != nil { return nil, false }
        append(&upload, path)
    }
    if len(upload) > 5 {
        if _, uploaded := run(upload[:], data); !uploaded { return nil, false }
    }
    return counts, true
}

summary :: proc(counts: Counts, views: []string) -> string {
    Row :: struct { id: string, count: i64 }
    ranked := make([]Row, len(views))
    for id, i in views { ranked[i] = {id, counts[id]} }
    slice.sort_by(ranked, proc(a, b: Row) -> bool {
        if a.count != b.count { return a.count > b.count }
        return a.id < b.id
    })
    b := strings.builder_make()
    fmt.sbprintf(&b, "### Approximate lifetime opens\n\nSite loads (including direct article links): %d\n\nView | Image requests\n---|---:\n", counts["site"])
    for row in ranked { fmt.sbprintf(&b, "`%s` | %d\n", row.id, row.count) }
    return strings.to_string(b)
}

publish :: proc(path, repo, sha, summary_path: string, run: GH = gh, data: rawptr = nil) -> bool {
    if repo == "" || sha == "" || summary_path == "" { return false }
    bytes, err := os.read_entire_file(path, context.allocator)
    if err != nil { return false }
    source := string(bytes)
    views, valid := view_ids(source)
    if !valid { return false }
    counted, transformed := counted_html(source, repo, views)
    if !transformed { return false }
    keys := make([dynamic]string)
    append(&keys, "site")
    append(&keys, ..views)
    counts, prepared := prepare(repo, sha, keys[:], run, data)
    if !prepared { return false }
    report, open_err := os.open(summary_path, {.Write, .Create, .Append})
    if open_err != nil { return false }
    text := summary(counts, views)
    n, write_err := os.write(report, transmute([]byte)text)
    close_err := os.close(report)
    if write_err != nil || n != len(text) || close_err != nil { return false }
    // Keep the offline HTML intact until all remote setup and local writes succeed.
    temporary := fmt.aprintf("%s.tmp", path)
    defer os.remove(temporary)
    if os.write_entire_file(temporary, transmute([]byte)counted) != nil { return false }
    return os.rename(temporary, path) == nil
}

main :: proc() {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    if !publish("_site/index.html", os.get_env("GITHUB_REPOSITORY", context.allocator),
        os.get_env("GITHUB_SHA", context.allocator), os.get_env("GITHUB_STEP_SUMMARY", context.allocator)) {
        fmt.eprintln("Page-count setup failed; keeping the offline site.")
        os.exit(1)
    }
}
