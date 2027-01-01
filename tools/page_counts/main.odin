package main

import "../html"
import "core:encoding/base64"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:time"

GIF :: "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"
VISITS :: "<!-- VISITS -->"
BODY :: `<body id="top">`
Counts :: map[string]u64

// Only accept names that are safe in the repository URL.
valid_name :: proc(name: string, allow_dots := false) -> bool {
	if name == "" {return false}
	for c in transmute([]byte)name {
		if allow_dots && c == '.' {continue}
		if !html.html_letter(c) && !(c >= '0' && c <= '9') && c != '-' && c != '_' {
			return false
		}
	}
	return true
}

asset_counts :: proc(tsv: string) -> (Counts, bool) {
	counts := make(Counts)
	for line in strings.split_lines(tsv) {
		if line == "" {continue}
		fields := strings.split(line, "\t")
		if len(fields) != 2 || fields[0] == "" || fields[0] in counts {return nil, false}
		count, ok := strconv.parse_u64(fields[1], 10)
		if !ok || fmt.aprintf("%d", count) != fields[1] {return nil, false}
		counts[fields[0]] = count
	}
	return counts, true
}

estimate :: proc(visits: u64, now: time.Time) -> string {
	count := fmt.aprintf("%d", visits)
	b := strings.builder_make()
	strings.write_string(&b, "About ")
	for digit, i in count {
		if i > 0 && (len(count) - i) % 3 == 0 {
			strings.write_byte(&b, ',')
		}
		strings.write_byte(&b, byte(digit))
	}
	year, month, day := time.date(now)
	unit := "visit" if visits == 1 else "visits"
	fmt.sbprintf(&b, " %s as of %d %v %d", unit, day, month, year)
	return strings.to_string(b)
}

counted_html :: proc(source, repo: string, visits: u64) -> (string, bool) {
	if strings.count(source, VISITS) != 1 || strings.count(source, BODY) != 1 {
		return "", false
	}
	parts := strings.split(repo, "/")
	if len(parts) != 2 || !valid_name(parts[0]) || !valid_name(parts[1], allow_dots = true) {
		return "", false
	}

	style := strings.concatenate(
		{
			`<meta name="referrer" content="no-referrer">
<style media="screen">
body::after { position:fixed; top:0; left:0; width:1px; height:1px; pointer-events:none; content:""; background-image:url("https://github.com/`,
			repo,
			`/releases/download/page-counts-v1/site.gif") }
</style>
`,
			BODY,
		},
	)
	result, _ := strings.replace_all(source, BODY, style)
	result, _ = strings.replace_all(result, VISITS, estimate(visits, time.now()))
	return result, true
}

write :: proc(dir, name: string, data: []byte) -> bool {
	path := fmt.aprintf("%s/%s", dir, name)
	if err := os.write_entire_file(path, data); err != nil {
		fmt.eprintf("Cannot write %s: %v\n", path, err)
		return false
	}
	return true
}

// Write only to the staging directory. The workflow publishes this HTML
// once the site counter is available.
stage :: proc(dir, source, repo, tsv: string) -> bool {
	counts, listed := asset_counts(tsv)
	if !listed {return false}
	page, ok := counted_html(source, repo, counts["site.gif"])
	if !ok {return false}

	if "site.gif" not_in counts {
		image, err := base64.decode(GIF)
		if err != nil || !write(dir, "site.gif", image) {return false}
	}
	return write(dir, "index.html", transmute([]byte)page)
}

main :: proc() {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	if len(os.args) != 2 {
		fmt.eprintln("Usage: page-counts <staging directory>")
		os.exit(1)
	}
	dir := os.args[1]
	repo := os.get_env("GITHUB_REPOSITORY", context.allocator)
	page, page_err := os.read_entire_file("_site/index.html", context.allocator)
	assets, asset_err := os.read_entire_file(fmt.aprintf("%s/assets.tsv", dir), context.allocator)
	if page_err != nil || asset_err != nil || !stage(dir, string(page), repo, string(assets)) {
		fmt.eprintln("Could not prepare visit estimates. Keeping the offline site.")
		os.exit(1)
	}
}
