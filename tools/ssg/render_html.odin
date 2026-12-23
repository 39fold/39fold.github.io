package ssg

import "core:encoding/entity"
import "core:fmt"
import "core:mem/virtual"
import "core:strings"

write :: strings.write_string

render_html :: proc(arena: ^virtual.Arena, article: string, heading_slug: proc(text: string) -> string = nil) -> string {
    context.allocator = virtual.arena_allocator(arena)
    doc := Document{
        links=make(map[string]Destination), notes=make(map[string]^Note),
        heading_slug=heading_slug, heading_counts=make(map[string]int),
    }
    lines := strings.split_lines(article)
    if len(lines) > 0 && lines[len(lines)-1] == "" { lines = lines[:len(lines)-1] }
    blocks := parse_blocks(&doc, lines)
    out := strings.builder_make()
    render_blocks(&doc, &out, blocks)
    return strings.to_string(out)
}

escaped :: proc(s: string, extension := false) -> string {
    result, _ := entity.escape_html(s)
    // Preserve the site's existing spelling of quotes inside GFM extensions.
    if extension {
        result, _ = strings.replace_all(result, "&#34;", "&quot;")
        result, _ = strings.replace_all(result, "&#39;", "'")
    }
    return result
}

write_url :: proc(out: ^strings.Builder, url: string) {
    hex := "0123456789ABCDEF"
    for c in transmute([]byte)url {
        if letter(c) || digit(c) || has("!#$%()*+,-./:;=?@_~", c) {
            strings.write_byte(out, c)
        } else if c == '&' { write(out, "&amp;") }
        else if c == '\'' { write(out, "&#39;") }
        else {
            strings.write_byte(out, '%')
            strings.write_byte(out, hex[c>>4])
            strings.write_byte(out, hex[c&15])
        }
    }
}

write_tokens :: proc(doc: ^Document, out: ^strings.Builder, tokens: []Inline, refs: []Reference, extension: bool) {
    strike := 0
    for t in tokens {
        gfm := extension || strike > 0
        switch t.kind {
        case .Text: write(out, escaped(t.text, gfm))
        case .HTML: write(out, t.text)
        case .Code: fmt.sbprintf(out, "<code>%s</code>", escaped(t.text, gfm))
        case .Soft: write(out, "\n")
        case .Hard: write(out, "<br />")
        case .Marker:
            if t.closing == "</del>" { strike -= 1 }
            if t.opening == "<del>" { strike += 1 }
            write(out, t.closing)
            write(out, t.text)
            write(out, t.opening)
        case .Reference:
            render_reference(doc, out, refs, t.reference)
        case .Image, .Link:
            image := t.kind == .Image
            write(out, "<img src=\"" if image else "<a href=\"")
            write_url(out, t.target.url)
            strings.write_byte(out, '"')
            if image { fmt.sbprintf(out, " alt=\"%s\"", escaped(plain_text(t.children, true), gfm)) }
            if !gfm || t.target.title != "" { fmt.sbprintf(out, " title=\"%s\"", escaped(t.target.title, gfm)) }
            if image { write(out, " />"); continue }
            label := t.text
            if len(t.children) > 0 && t.children[0].kind == .Text { label = t.children[0].text }
            if !gfm && label != "" && label == t.target.url { write(out, " class=\"direct\"") }
            write(out, ">")
            write(out, escaped(t.text, gfm))
            write_tokens(doc, out, t.children, refs, gfm)
            write(out, "</a>")
        }
    }
}

render_inline :: proc(doc: ^Document, out: ^strings.Builder, s: string, notes: bool, extension := false, level := 0) {
    refs: [dynamic]Reference
    tokens := parse_inline(doc, s, &refs if notes else nil)
    if level > 0 {
        fmt.sbprintf(out, "<h%d", level)
        if doc.heading_slug != nil && notes {
            id := doc.heading_slug(plain_text(tokens))
            doc.heading_counts[id] += 1
            if n := doc.heading_counts[id]; n > 1 { id = fmt.aprintf("%s-%d", id, n) }
            fmt.sbprintf(out, " id=\"%s\"", escaped(id))
        } else if level <= 3 && notes {
            doc.heading_count += 1
            fmt.sbprintf(out, " id=\"heading-%d-%d\"", level, doc.heading_count)
        }
        write(out, ">")
    }
    write_tokens(doc, out, tokens, refs[:], extension)
    if level > 0 { fmt.sbprintf(out, "</h%d>\n", level) }
}

render_blocks :: proc(doc: ^Document, out: ^strings.Builder, blocks: []Block, tight := false, notes := true, extension := false) {
    for block in blocks {
        bare := tight && block.kind == .Paragraph
        if !bare && len(out.buf) > 0 && out.buf[len(out.buf)-1] != '\n' { write(out, "\n") }
        switch block.kind {
        case .Paragraph:
            if !bare { write(out, "<p>") }
            render_inline(doc, out, block.text, notes, extension)
            if !bare { write(out, "</p>\n") }
        case .Heading: render_inline(doc, out, block.text, notes, extension, block.number)
        case .HTML: write(out, block.text); write(out, "\n")
        case .Rule: write(out, "<hr />\n")
        case .Code:
            write(out, "<pre><code")
            if fields := strings.fields(block.info); len(fields) > 0 {
                language := fields[0]
                write(out, " class=\"")
                if !starts(language, "language-") { write(out, "language-") }
                write(out, escaped(language))
                write(out, "\"")
            }
            write(out, ">")
            write(out, escaped(block.text))
            write(out, "</code></pre>\n")
        case .Quote:
            write(out, "<blockquote>\n")
            render_blocks(doc, out, block.children, false, notes, extension)
            write(out, "</blockquote>\n")
        case .Table: render_table(doc, out, block, notes)
        case .List:
            fmt.sbprintf(out, "<%s", block.info)
            if block.info == "ol" && block.number != 1 { fmt.sbprintf(out, " start=\"%d\"", block.number) }
            write(out, ">\n")
            render_blocks(doc, out, block.children, !block.loose, notes, extension)
            fmt.sbprintf(out, "</%s>\n", block.info)
        case .Item:
            write(out, "<li>")
            if block.info != "" {
                write(out, "<input type=\"checkbox\"")
                if block.info == "checked" { write(out, " checked=\"\"") }
                write(out, " disabled=\"\" /> ")
            }
            render_blocks(doc, out, block.children, tight, notes, extension || block.info != "")
            write(out, "</li>\n")
        }
    }
}
