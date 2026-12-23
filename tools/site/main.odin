package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:encoding/json"
import "core:mem/virtual"
import "core:slice"

Post :: struct { title, date: string, tags: []string, url, content: string }
Document :: struct { title, date, layout: string, tags: []string, draft: bool, body: string }
check :: proc(ok: bool, message: string) { if !ok { fmt.eprintln(message); os.exit(1) } }
read :: proc(path: string) -> string {
    bytes, err := os.read_entire_file(path, context.allocator)
    check(err == nil, fmt.aprintf("%s: %v", path, err))
    return string(bytes)
}
write :: proc(path, text: string) {
    dir, _ := os.split_path(path)
    if dir != "" { err := os.make_directory_all(dir); check(err == nil || err == .Exist, concat("cannot create ", dir)) }
    check(os.write_entire_file(path, (transmute([]byte)text)) == nil, concat("cannot write ", path))
}
scalar :: proc(s: string) -> string {
    v := strings.trim_space(s)
    if len(v) >= 2 && v[0] == '"' && v[len(v)-1] == '"' {
        decoded: string
        check(json.unmarshal((transmute([]byte)v), &decoded) == nil, concat("invalid quoted metadata: ", v))
        return decoded
    }
    if len(v) >= 2 && v[0] == '\'' && v[len(v)-1] == '\'' { return replace(v[1:len(v)-1], "''", "'") }
    return v
}
front_matter :: proc(source, filename: string) -> Document {
    s := replace(source, "\r\n", "\n")
    d := Document{body=s}
    if !strings.has_prefix(s, "---\n") { return d }
    end := strings.index(s[4:], "\n---")
    check(end >= 0, concat(filename, ": unterminated front matter"))
    lines := strings.split_lines(s[4:4+end])
    for i := 0; i < len(lines); i += 1 {
        line := strings.trim_space(lines[i])
        if line == "" || strings.has_prefix(line, "#") { continue }
        colon := strings.index_byte(line, ':')
        check(colon > 0, fmt.aprintf("%s:%d: invalid metadata", filename, i+2))
        key := line[:colon]
        value := strings.trim_space(line[colon+1:])
        // YAML formatters may put a flow list on the line after its key.
        if key == "tags" {
            for value == "" && i+1 < len(lines) {
                i += 1
                value = strings.trim_space(lines[i])
                if strings.has_prefix(value, "#") { value = "" }
            }
        }
        if strings.has_prefix(value, "[") {
            for !strings.has_suffix(strings.trim_space(value), "]") && i+1 < len(lines) { i += 1; value = concat(value, lines[i]) }
            check(strings.has_suffix(strings.trim_space(value), "]"), concat(filename, ": unterminated list"))
        }
        switch key {
        case "title": d.title = scalar(value)
        case "date": d.date = scalar(value)
        case "layout": d.layout = scalar(value)
        case "draft": d.draft = value == "true"
        case "tags":
            check(strings.has_prefix(value, "[") && strings.has_suffix(value, "]"), concat(filename, ": tags must be a flow list"))
            tags: [dynamic]string
            for tag in strings.split(value[1:len(value)-1], ",") { if t := scalar(tag); t != "" { append(&tags, t) } }
            d.tags = tags[:]
        }
    }
    d.body = strings.trim_prefix(s[4+end+4:], "\n")
    return d
}
valid_date :: proc(s: string) -> bool {
    if len(s) != 10 || s[4] != '-' || s[7] != '-' { return false }
    y, yo := strconv.parse_int(s[:4]); m, mo := strconv.parse_int(s[5:7]); d, do_ok := strconv.parse_int(s[8:])
    if !yo || !mo || !do_ok || y < 1 || m < 1 || m > 12 || d < 1 { return false }
    days := [12]int{31,28,31,30,31,30,31,31,30,31,30,31}
    if y%4 == 0 && (y%100 != 0 || y%400 == 0) { days[1] = 29 }
    return d <= days[m-1]
}
format_date :: proc(s: string) -> string {
    check(valid_date(s), concat("invalid post date: ", s))
    d, _ := strconv.parse_int(s[8:])
    return fmt.aprintf("%s %d, %s", month_name(s), d, s[:4])
}

// Paths in the Markdown remain stable. The single document maps them to fragments.
load_posts :: proc() -> [dynamic]Post {
    posts: [dynamic]Post
    urls := make(map[string]bool)
    files, err := os.read_all_directory_by_path("content/posts", context.allocator)
    check(err == nil, "cannot read content/posts")
    for file in files {
        name := file.name
        if file.type == .Directory || !strings.has_suffix(name, ".md") { continue }
        check(len(name) > 14 && valid_date(name[:10]) && name[10] == '-', concat("invalid filename: ", name))
        d := front_matter(read(file.fullpath), name)
        if d.draft { continue }
        check(d.title != "" && d.layout == "post" && len(d.tags) > 0, concat(name, ": title, layout and tags required"))
        check(d.date == name[:10], concat(name, ": date does not match filename"))
        post_slug := name[11:len(name)-3]
        check(!strings.has_suffix(post_slug, ".html"), concat("invalid slug: ", post_slug))
        url := fmt.aprintf("/posts/%s.html", post_slug)
        check(!urls[url], concat("duplicate URL: ", url))
        urls[url] = true
        append(&posts, Post{d.title, d.date, d.tags, url, markdown(d.body)})
    }
    slice.sort_by(posts[:], proc(a,b: Post) -> bool {
        if a.date != b.date { return a.date > b.date }
        return a.title < b.title
    })
    return posts
}

load_page :: proc(name: string) -> Post {
    d := front_matter(read(concat(concat("content/pages/", name), ".md")), name)
    lines := strings.split_lines(strings.trim_space(d.body))
    check(len(lines)>0 && strings.has_prefix(lines[0], "# "), concat(name, ": missing page title"))
    title := d.title; if title == "" { title = lines[0][2:] }
    body := strings.trim_space(strings.trim_prefix(strings.trim_space(d.body), lines[0]))
    content := markdown(body)
    if name == "about" { content = replace(content, "<!-- VAULT -->", vault_svg()) }
    if name == "sourcegrove" { content = hubble_article(content) }
    return Post{title=title, url=fmt.aprintf("/%s.html", name), content=content}
}

STANDALONE_PAGES :: [?]string{"about", "aihub", "sourcegrove"}

home_content :: proc() -> string {
    home := #load("../../site/home.html", string)
    // Repeat the front edge along the depth of each outer face.
    INTERVALS :: 28
    for face in ([]string{"bottom", "top"}) {
        lines := strings.builder_make()
        for i in 1..<INTERVALS {
            t := f64(i) / INTERVALS
            fmt.sbprintf(&lines, `<use href="#fold-%s" x="%.2f" y="%.2f"/>`, face, 169*t, -65*t)
        }
        home = replace(home, fmt.aprintf("<!-- LINES %s -->", face), strings.to_string(lines))
    }
    return home
}
main :: proc() {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    usage :: "Usage: odin run tools/site -- build|single|audit|verify"
    check(len(os.args) == 2, usage)
    switch os.args[1] {
    case "build": build_single("_site")
    case "single": build_single(".build/single")
    case "audit": audit()
    case "verify": verify(read("_site/index.html"), load_posts()[:])
    case: check(false, usage)
    }
}

concat :: proc(a,b: string) -> string { return strings.concatenate({a,b}) }
replace :: proc(s,a,b: string) -> string { r,_ := strings.replace_all(s,a,b); return r }
