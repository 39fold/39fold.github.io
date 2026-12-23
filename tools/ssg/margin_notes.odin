package ssg

import "core:fmt"
import "core:strings"

Note :: struct {
    label: string,
    body: []Block,
    number, uses: int,
    html: string,
}

Reference :: struct {
    note: ^Note,
    link_id, note_id: string,
    first: bool,
}

add_reference :: proc(doc: ^Document, refs: ^[dynamic]Reference, note: ^Note) -> int {
    if note.uses == 0 {
        doc.note_count += 1
        note.number = doc.note_count
    }
    note.uses += 1
    suffix := escaped(note.label)
    if note.uses > 1 { suffix = fmt.aprintf("%s-%d", suffix, note.uses) }
    prefix := "footnote-" if note.uses == 1 else "sidenote-"
    ref := Reference{note, strings.concatenate({"footnote-ref-", suffix}), strings.concatenate({prefix, suffix}), note.uses == 1}
    append(refs, ref)
    return len(refs^)-1
}

// Each paragraph, heading or table cell owns a group. Repeated markers
// share one body in the group but each has a separate return link.
render_reference :: proc(doc: ^Document, out: ^strings.Builder, refs: []Reference, index: int) {
    ref := refs[index]
    number := ref.note.number
    fmt.sbprintf(out, `&#8288;<a class="sidenote-number" id="%s" href="#%s" role="doc-noteref" aria-label="Read note %d"><sup>%d</sup></a>`,
        ref.link_id, ref.note_id, number, number)
    if index != 0 { return }
    write(out, `<span class="sidenote" role="note" tabindex="-1">`)
    if number == 1 && ref.first { write(out, `<span id="footnote-label" class="sr-only">Notes</span>`) }
    included := make(map[^Note]bool)
    for entry, i in refs {
        note := entry.note
        if included[note] { continue }
        included[note] = true
        if note.html == "" {
            b := strings.builder_make()
            render_blocks(doc, &b, note.body, false, false)
            note.html = inline_note_blocks(strings.to_string(b))
        }
        fmt.sbprintf(out, `<span class="sidenote-entry" id="%s"><span class="sidenote-mark">%d</span> %s`,
            entry.note_id, note.number, note.html)
        for other, j in refs {
            if other.note != note { continue }
            if i != j { fmt.sbprintf(out, `<span id="%s"></span>`, other.note_id) }
            fmt.sbprintf(out, ` <a class="sidenote-backref" href="#%s" aria-label="Back to reference %d">↩</a>`,
                other.link_id, note.number)
        }
        write(out, "</span>")
    }
    write(out, "</span>")
}

// Represent note blocks as styled spans so they remain valid inside paragraphs.
inline_note_blocks :: proc(html: string) -> string {
    b := strings.builder_make()
    for i := 0; i < len(html); /**/ {
        if html[i] != '<' { strings.write_byte(&b, html[i]); i += 1; continue }
        end := strings.index_byte(html[i:], '>')
        if end < 0 { strings.write_string(&b, html[i:]); break }
        tag := html[i+1:i+end]
        closing := strings.has_prefix(tag, "/")
        name := strings.trim_prefix(tag, "/")
        if space := strings.index_any(name, " \t\n/"); space >= 0 { name = name[:space] }
        switch name {
        case "p", "pre", "ul", "ol", "li", "blockquote", "div", "section",
             "h1", "h2", "h3", "h4", "h5", "h6", "table", "thead", "tbody", "tr", "th", "td":
            if closing { strings.write_string(&b, "</span>") } else {
                fmt.sbprintf(&b, "<span class=\"sidenote-%s\"", name)
                if name == "ul" || name == "ol" { strings.write_string(&b, " role=\"list\"") }
                if name == "li" { strings.write_string(&b, " role=\"listitem\"") }
                strings.write_byte(&b, '>')
            }
        case "hr": strings.write_string(&b, "<span class=\"sidenote-rule\"></span>")
        case: strings.write_string(&b, html[i:i+end+1])
        }
        i += end+1
    }
    return strings.to_string(b)
}
