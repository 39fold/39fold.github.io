package main

import "core:encoding/endian"
import "core:fmt"
import "core:strings"
import "core:unicode"
import "core:unicode/utf8"

// A separate, directly openable reading copy. Slugs stay stable as posts are added.
single_id :: proc(path: string, fragment := "") -> string {
    name := strings.trim_suffix(strings.trim_prefix(path, "/"), ".html")
    if name == "index" { name = "top" }
    if name == "archive" { name = "index" }
    if strings.has_prefix(name, "posts/") { name = concat("note-", name[6:]) }
    if fragment != "" { return strings.concatenate({name, ":", fragment}) }
    return name
}

single_image :: proc(token: HTML_Token, page: string) -> string {
    src, _ := html_attribute(token, "src")
    alt, _ := html_attribute(token, "alt")
    path, _, local := resolve_link(page, src)
    // The remote diagrams are already inside links to the original article.
    if !local { return escape(alt) }
    check(strings.has_prefix(path, "/images/"), concat("Unexpected image path ", path))
    data := read(concat("site", path))
    // Reserve the space before loading. Otherwise earlier diagrams can move a
    // reader away from a fragment near the end of the document.
    check(len(data) >= 24 && data[:8] == "\x89PNG\r\n\x1a\n" && data[12:16] == "IHDR", concat("Expected PNG ", path))
    bytes := transmute([]byte)data
    width := endian.unchecked_get_u32be(bytes[16:20])
    height := endian.unchecked_get_u32be(bytes[20:24])
    return fmt.aprintf(`<img loading="lazy" src="%s" alt="%s" width="%d" height="%d">`,
        escape(replace(path[1:], " ", "%20")), escape(alt), width, height)
}

// Rewrite actual attributes only, leaving literal code examples and prose intact.
single_content :: proc(p: Post) -> string {
    b := strings.builder_make()
    scanner := HTML_Scanner{source=p.content}
    defer delete(scanner.elements)
    offset := 0
    for {
        token, ok := html_next(&scanner)
        if !ok { break }
        // The site title and article titles occupy heading levels one and two.
        if len(token.name) == 2 && token.name[0] == 'h' && token.name[1] >= '1' && token.name[1] <= '5' {
            digit := token.start + (3 if token.closing else 2)
            strings.write_string(&b, p.content[offset:digit])
            strings.write_byte(&b, max('3', token.name[1]+1))
            offset = digit+1
        }
        if token.name == "" || token.closing { continue }
        if token.name == "img" {
            strings.write_string(&b, p.content[offset:token.start])
            strings.write_string(&b, single_image(token, p.url))
            offset = token.end
            continue
        }
        attrs := HTML_Attributes{source=token.attributes}
        for {
            key, value, found := html_next_attribute(&attrs)
            if !found { break }
            if key != "id" && key != "href" { continue }
            decoded, _ := html_attribute(token, key)
            target := single_id(p.url, decoded)
            if key == "href" {
                path, fragment, local := resolve_link(p.url, decoded)
                if !local { continue }
                target = fragment_href(single_id(path, fragment))
            }
            // The scanner offset includes the closing quote for quoted values.
            end := token.end - 1 - len(token.attributes) + attrs.offset
            if p.content[end-1] == '"' || p.content[end-1] == '\'' { end -= 1 }
            strings.write_string(&b, p.content[offset:end-len(value)])
            strings.write_string(&b, escape(target))
            offset = end
        }
    }
    strings.write_string(&b, p.content[offset:])
    return strings.to_string(b)
}

single_index :: proc(posts: []Post) -> string {
    b := strings.builder_make()
    years := strings.builder_make()
    year := ""
    for p in posts {
        if p.date[:4] != year {
            year = p.date[:4]
            fmt.sbprintf(&years, `<a href="#y%s">%s</a>`, year, year)
            fmt.sbprintf(&b, `<h3 id="y%s">%s</h3>`, year, year)
        }
        // Keep the author's emoji in the article, align text in the compact index.
        title := p.title
        first, size := utf8.decode_rune(title)
        if unicode.is_emoji_extended_pictographic(first) {
            rest := strings.trim_prefix(title[size:], "\uFE0F")
            if strings.has_prefix(rest, " ") { title = rest[1:] }
        }
        minutes := max(1, (len(strings.fields(search_text(p.content)))+199)/200)
        fmt.sbprintf(&b, `<a class="row" href="#%s"><time datetime="%s">%s %s</time><span>%s</span><small>%d min</small></a>`,
            escape(single_id(p.url)), p.date, p.date[8:], month_name(p.date)[:3], escape(title), minutes)
    }
    return fmt.aprintf(`<div class="years"><h2>%d notes</h2>%s</div>%s`, len(posts), strings.to_string(years), strings.to_string(b))
}

single_page :: proc(posts: []Post) -> string {
    b := strings.builder_make()
    template := replace(#load("../../site/single.html", string), "<!-- STYLE -->", #load("../../site/single.css", string))
    lines := strings.builder_make()
    for i in 0..<28 {
        fmt.sbprintf(&lines, `<path d="M-6 %d C90 %d 104 %d 206 %d S340 %d 426 %d V248 H-6Z"/>`,
            150+2*i, 155+i, 22+6*i, 103+4*i, 40+6*i, 76+5*i)
    }
    strings.write_string(&b, replace(template, "<!-- LINES -->", strings.to_string(lines)))
    strings.write_string(&b, single_index(posts))
    strings.write_string(&b, `</section></div><section id="topics" class="view"><h2>Topics</h2>`)
    for topic in topic_archives_for(posts) {
        fmt.sbprintf(&b, `<details><summary>%s <small>%d</small></summary><ul>`, escape(topic.title), len(topic.posts))
        for p in topic.posts {
            fmt.sbprintf(&b, `<li><a href="#%s">%s</a></li>`, escape(single_id(p.url)), escape(p.title))
        }
        strings.write_string(&b, "</ul></details>")
    }
    strings.write_string(&b, "</section>")
    for p in posts {
        article := p
        article.content = concat(table_of_contents(p.content), p.content)
        fmt.sbprintf(&b, `<article id="%s" class="view"><time datetime="%s">%s</time><h2>%s</h2><p class="tags">%s</p>%s<a class="back" href="#index">← All notes</a></article>`,
            escape(single_id(p.url)), p.date, format_date(p.date), escape(p.title), escape(strings.join(p.tags, " · ")),
            single_content(article))
    }
    for name in ([]string{"aihub", "about"}) {
        p := load_page(name)
        fmt.sbprintf(&b, `<article id="%s" class="view"><h2>%s</h2>%s</article>`, name, escape(p.title), single_content(p))
    }
    strings.write_string(&b, `</main><footer><a href="#top">↑ Top</a> · Generated with Odin · <a href="https://github.com/ai-mindset/ai-mindset.github.io">Source</a> · <a rel="license" href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a></footer></body></html>`)
    return strings.to_string(b)
}

build_single :: proc() {
    posts := load_posts()
    html := single_page(posts[:])
    ids := make(map[string]bool)
    for id in attributes(html, "id") {
        check(!ids[id], concat("Duplicate ID ", id))
        ids[id] = true
    }
    for href in attributes(html, "href") {
        if strings.has_prefix(href, "#") {
            id, ok := percent_decode(href[1:])
            check(ok && ids[id], concat("Missing target ", href))
        }
    }
    copy_tree("site/images", ".build/single/images")
    write(".build/single/index.html", html)
    fmt.printf("Built .build/single/index.html (%d notes, %d bytes).\n", len(posts), len(html))
}
