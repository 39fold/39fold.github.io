package main

import "core:fmt"
import "core:net"
import "core:os"
import "core:strings"
import "core:strconv"

without_fences :: proc(body: string) -> string {
    b := strings.builder_make(); in_fence := false
    for line in strings.split_lines(body) {
        if strings.has_prefix(strings.trim_space(line), "```") { in_fence = !in_fence; continue }
        if !in_fence { strings.write_string(&b, concat(line, "\n")) }
    }
    return strings.to_string(b)
}
audit :: proc() {
    _ = load_posts()
    for dir in ([]string{"content/posts", "content/pages"}) {
        entries, err := os.read_all_directory_by_path(dir, context.allocator); check(err == nil, concat("cannot audit ", dir))
        for entry in entries {
            if !strings.has_suffix(entry.name, ".md") { continue }
            path := concat(concat(dir, "/"), entry.name)
            d := front_matter(read(path), path)
            prose := without_fences(d.body)
            for bad in ([]string{"—", "–", "\\ ", "{{ site.baseurl", "{% link", "https://39fold.github.io/", "raw.githubusercontent.com/39fold/39fold.github.io"}) {
                check(!strings.contains(prose, bad), concat(concat(path, ": disallowed content pattern: "), bad))
            }
            if dir == "content/posts" { check(strings.contains(prose, "**TL;DR:**") && strings.contains(prose, "<!--more-->"), concat(path, ": missing summary or excerpt marker")) }
            definitions := make(map[string]int); references := make(map[string]int)
            rest := prose
            for {
                at := strings.index(rest, "[^"); if at<0 { break }
                rest = rest[at+2:]; end := strings.index_byte(rest, ']'); if end<0 { break }
                label := rest[:end]; tail := rest[end+1:]
                if strings.has_prefix(tail, ":") { definitions[label]+=1 } else { references[label]+=1 }
                rest = tail
            }
            for label, count in definitions { check(count == 1 && references[label]>0, concat(concat(path, ": duplicate or unused footnote: "), label)) }
            for label in references { check(definitions[label] == 1, concat(concat(path, ": undefined footnote: "), label)) }
        }
    }
    fmt.println("Content audit passed.")
}
attributes :: proc(html, key: string, scripting_disabled: bool = false) -> [dynamic]string {
    values: [dynamic]string
    scanner := HTML_Scanner{source=html,scripting_disabled=scripting_disabled}
    defer delete(scanner.elements)
    for {
        token, ok := html_next(&scanner)
        if !ok { break }
        if token.name == "" || token.closing { continue }
        if value, found := html_attribute(token,key); found { append(&values,value) }
    }
    return values
}
percent_decode :: proc(s: string) -> (string, bool) {
    b:=strings.builder_make()
    for i:=0; i<len(s); i+=1 {
        if s[i]=='%' {
            if i+2>=len(s) { return "",false }
            n,ok:=strconv.parse_uint(s[i+1:i+3],16); if !ok { return "",false }
            strings.write_byte(&b,byte(n)); i+=2
        } else { strings.write_byte(&b,s[i]) }
    }
    return strings.to_string(b),true
}
site_authority :: proc(authority: string) -> bool {
    host := authority
    if colon := strings.index_byte(authority, ':'); colon >= 0 {
        host = authority[:colon]
        port := authority[colon+1:]
        if port != "" && strings.trim_left(port, "0") != "443" { return false }
    }
    return strings.equal_fold(host, "39fold.github.io")
}

resolve_link :: proc(page, ref: string) -> (string,string,bool) {
    // Delimiters must be literal. Encoded '?' and '#' belong to the path.
    raw := strings.trim_space(ref)
    fragment := ""
    if hash := strings.index_byte(raw, '#'); hash >= 0 {
        fragment = raw[hash+1:]
        raw = raw[:hash]
    }
    if query := strings.index_byte(raw, '?'); query >= 0 { raw = raw[:query] }
    if strings.has_prefix(raw, "//") { raw = concat("https:", raw) }
    if first := strings.index_any(raw, ":/"); first >= 0 && raw[first] == ':' {
        scheme, host, absolute_path, _, _ := net.split_url(raw)
        if !strings.equal_fold(scheme, "https") || !site_authority(host) { return "","",false }
        raw = absolute_path
    }
    path, ok := percent_decode(raw); check(ok,"invalid URL escape")
    fragment, ok = percent_decode(fragment); check(ok,"invalid fragment escape")
    if path=="" { path=page } else if path[0]!='/' { dir,_:=os.split_path(page); path=concat(concat(dir, "/"), path) }
    clean:[dynamic]string
    for segment in strings.split(path,"/") {
        if segment=="" || segment=="." { continue }
        if segment==".." { check(len(clean)>0,"link escapes site"); resize(&clean,len(clean)-1) } else { append(&clean,segment) }
    }
    target:=concat("/", strings.join(clean[:],"/"))
    if target == "/" { target = "/index.html" } else if strings.has_suffix(path, "/") { target = concat(target, "/index.html") }
    return target,fragment,true
}

verify :: proc(html: string, posts: []Post) {
    check(strings.has_prefix(html, "<!DOCTYPE html>") && strings.contains(html, "</html>"), "incomplete HTML")
    for placeholder in ([]string{"<!-- VAULT", "<!-- RIBS", "<!-- HOME", "<!-- MARK", "<!-- FAVICON", "<!-- STYLE", "<!-- LINES"}) {
        check(!strings.contains(html, placeholder), concat("Unresolved template: ", placeholder))
    }
    ids := make(map[string]bool)
    for id in attributes(html, "id") {
        check(id != "" && !ids[id], concat("Empty or duplicate ID: ", id))
        ids[id] = true
    }
    for id in ([]string{"home", "work", "index", "topics"}) { check(ids[id], concat("Missing view: ", id)) }
    for name in STANDALONE_PAGES { check(ids[name], concat("Missing page: ", name)) }
    for p in posts { check(ids[single_id(p.url)], concat("Missing article: ", p.url)) }
    for href in attributes(html, "href") {
        if strings.has_prefix(href, "#") {
            id, ok := percent_decode(href[1:])
            check(ok && ids[id], concat("Missing target: ", href))
        } else {
            _, _, local := resolve_link("/index.html", href)
            check(!local, concat("Unconverted local link: ", href))
        }
    }
    for src in attributes(html, "src") {
        check(strings.has_prefix(src, "data:image/png;base64,"), "Non-embedded image or script")
    }
    fmt.printf("Verified %d notes, %d pages and all fragment links.\n", len(posts), len(STANDALONE_PAGES))
}
