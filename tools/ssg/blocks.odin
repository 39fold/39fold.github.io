package ssg

import "core:strconv"
import "core:strings"

// Parse blocks first so even the first line can refer to definitions at EOF.
// Every slice and map belongs to the caller's per-document arena.
Document :: struct {
    links: map[string]Destination,
    notes: map[string]^Note,
    note_count: int,
    heading_slug: proc(text: string) -> string,
    heading_counts: map[string]int,
    heading_count: int,
}

Block :: struct {
    kind: enum {Paragraph, Heading, Rule, Code, HTML, Quote, List, Item, Table},
    text, info: string,
    number: int, // heading level or ordered list start
    loose: bool,
    children: []Block,
    align: []string,
    rows: [][]string,
}

trim :: proc(s: string) -> string { return strings.trim(s, " \t") }
left :: proc(s: string) -> string { return strings.trim_left(s, " \t") }
starts :: strings.has_prefix

run_length :: proc(s: string, marker: byte) -> int {
    n := 0
    for n < len(s) && s[n] == marker { n += 1 }
    return n
}

indent :: proc(s: string) -> int {
    n := 0
    for c in transmute([]byte)s {
        if c == ' ' { n += 1 } else if c == '\t' { n += 4 - n%4 } else { break }
    }
    return n
}

unindent :: proc(s: string, spaces: int) -> string {
    i, n := 0, 0
    for i < len(s) && n < spaces {
        if s[i] == ' ' { n += 1 } else if s[i] == '\t' { n += 4 - n%4 } else { break }
        i += 1
    }
    if n > spaces { return strings.concatenate({strings.repeat(" ", n-spaces), s[i:]}) }
    return s[i:]
}

heading :: proc(s: string) -> (int, string) {
    level := run_length(s, '#')
    if level == 0 || level > 6 || (level < len(s) && !space(s[level])) { return 0, "" }
    title := trim(s[level:])
    end := strings.trim_right(title, "#")
    if end == "" || space(end[len(end)-1]) { title = trim(end) }
    return level, title
}

rule :: proc(s: string) -> bool {
    if len(s) < 3 || !has("-*_", s[0]) { return false }
    n := 0
    for c in transmute([]byte)s {
        if c == s[0] { n += 1 } else if !space(c) { return false }
    }
    return n >= 3
}

fence :: proc(s: string) -> int {
    if len(s) < 3 || (s[0] != '`' && s[0] != '~') { return 0 }
    n := run_length(s, s[0])
    if n < 3 || (s[0] == '`' && has(s[n:], '`')) { return 0 }
    return n
}

Marker :: struct { bullet: byte, start, width: int, rest: string }

list_marker :: proc(line: string) -> Marker {
    s := left(line)
    if s == "" || indent(line) > 3 { return {} }
    i, start := 0, 0
    if digit(s[0]) {
        for i < len(s) && digit(s[i]) { i += 1 }
        if i > 9 || i == len(s) || (s[i] != '.' && s[i] != ')') { return {} }
        start, _ = strconv.parse_int(s[:i], 10)
    } else if !has("-*+", s[0]) { return {} }
    tail := s[i+1:]
    if tail != "" && !space(tail[0]) { return {} }
    gap := indent(tail)
    if gap == 0 || gap > 4 || left(tail) == "" { gap = 1 }
    return Marker{s[i], start, indent(line)+i+1+gap, unindent(tail, gap)}
}

// A blank terminator means the block runs until a blank line.
html_block :: proc(s: string, interrupt: bool) -> (string, bool) {
    if len(s) < 2 || s[0] != '<' { return "", false }
    if starts(s, "<!--") { return "-->", true }
    if starts(s, "<?") { return "?>", true }
    if starts(s, "<![CDATA[") { return "]]>", true }
    if starts(s, "<!") { return ">", true }
    name := strings.trim_prefix(s[1:], "/")
    end := strings.index_any(name, " \t/>")
    if end < 1 { return "", false }
    tag := strings.to_lower(name[:end])
    switch tag {
    case "script", "style", "pre", "textarea":
        if s[1] != '/' { return strings.concatenate({"</", tag, ">"}), true }
    case "address", "article", "aside", "base", "basefont", "blockquote", "body",
         "caption", "center", "col", "colgroup", "dd", "details", "dialog", "dir",
         "div", "dl", "dt", "fieldset", "figcaption", "figure", "footer", "form",
         "frame", "frameset", "h1", "h2", "h3", "h4", "h5", "h6", "head", "header",
         "hr", "html", "iframe", "legend", "li", "link", "main", "menu", "menuitem",
         "nav", "noframes", "ol", "optgroup", "option", "p", "param", "search",
         "section", "source", "summary", "table", "tbody", "td", "tfoot", "th",
         "thead", "title", "tr", "track", "ul":
        return "", true
    }
    return "", !interrupt && tag_length(s) == len(s)
}

interrupts :: proc(line: string) -> bool {
    if indent(line) > 3 { return false }
    s := trim(line)
    if s == "" || s[0] == '>' || fence(s) != 0 || rule(s) { return true }
    if level, _ := heading(s); level != 0 { return true }
    if _, ok := html_block(s, true); ok { return true }
    m := list_marker(line)
    return m.bullet != 0 && m.rest != "" && (m.start == 1 || m.bullet != '.' && m.bullet != ')')
}

parse_list :: proc(doc: ^Document, lines: []string, depth: int) -> (Block, int) {
    first := list_marker(lines[0])
    list := Block{kind=.List, number=first.start}
    if first.bullet == '.' || first.bullet == ')' { list.info = "ol" } else { list.info = "ul" }
    items: [dynamic]Block
    i := 0
    for i < len(lines) {
        m := list_marker(lines[i])
        if m.bullet != first.bullet || rule(trim(lines[i])) { break }
        item := Block{kind=.Item}
        if len(m.rest) >= 3 && m.rest[0] == '[' && m.rest[2] == ']' &&
           has(" xX", m.rest[1]) && (len(m.rest) == 3 || space(m.rest[3])) {
            item.info = "unchecked" if m.rest[1] == ' ' else "checked"
            m.rest = left(m.rest[3:])
        }
        body: [dynamic]string
        append(&body, m.rest)
        i += 1
        blanks := 0
        for i < len(lines) {
            line := lines[i]
            if left(line) == "" { blanks += 1; i += 1; continue }
            nested := indent(line) >= m.width
            if !nested && (blanks > 0 || list_marker(line).bullet != 0 || interrupts(line)) { break }
            for _ in 0..<blanks { append(&body, "") }
            blanks = 0
            append(&body, unindent(line, m.width))
            i += 1
        }
        item.children = parse_blocks(doc, body[:], depth+1)
        if len(item.children) > 1 {
            for row in body {
                if row == "" { list.loose = true; break }
            }
        }
        append(&items, item)
        if blanks > 0 && i < len(lines) && list_marker(lines[i]).bullet == first.bullet &&
           !rule(trim(lines[i])) { list.loose = true }
    }
    list.children = items[:]
    return list, i
}

parse_definition :: proc(doc: ^Document, lines: []string, depth: int) -> int {
    s := left(lines[0])
    if !starts(s, "[") { return 0 }
    end := strings.index(s, "]:")
    if end < 2 { return 0 }
    label, body := s[1:end], trim(s[end+2:])
    if strings.contains_any(label, "[]") || trim(label) == "" { return 0 }
    if label[0] != '^' {
        target, _, ok := destination(body, false)
        if !ok { return 0 }
        key := label_key(label)
        if key not_in doc.links { doc.links[key] = target }
        return 1
    }
    if len(label) < 2 { return 0 }
    key := label_key(label[1:])
    parts: [dynamic]string
    append(&parts, body)
    i, end_line := 1, 1
    for i < len(lines) {
        line := lines[i]
        if left(line) != "" {
            if indent(line) < 4 {
                if i > end_line || interrupts(line) || starts(left(line), "[") && strings.contains(line, "]:") { break }
            }
            end_line = i+1
        }
        append(&parts, unindent(line, 4))
        i += 1
    }
    if key not_in doc.notes {
        note := new(Note)
        note.label = label[1:]
        doc.notes[key] = note
        note.body = parse_blocks(doc, parts[:end_line], depth+1)
    }
    return end_line
}

parse_blocks :: proc(doc: ^Document, lines: []string, depth := 0) -> []Block {
    blocks: [dynamic]Block
    if depth > 64 {
        append(&blocks, Block{kind=.Paragraph, text=strings.join(lines, "\n")})
        return blocks[:]
    }
    for i := 0; i < len(lines); {
        line := lines[i]
        s := trim(line)
        if s == "" { i += 1; continue }
        if indent(line) >= 4 {
            body: [dynamic]string
            for i < len(lines) && (left(lines[i]) == "" || indent(lines[i]) >= 4) {
                append(&body, unindent(lines[i], 4))
                i += 1
            }
            for len(body) > 0 && trim(body[len(body)-1]) == "" { pop(&body) }
            append(&body, "")
            append(&blocks, Block{kind=.Code, text=strings.join(body[:], "\n")})
            continue
        }
        if n := fence(s); n != 0 {
            b := strings.builder_make()
            i += 1
            for i < len(lines) {
                row := lines[i]
                i += 1
                marker := trim(row)
                if indent(row) < 4 && len(marker) >= n && run_length(marker, s[0]) == len(marker) { break }
                strings.write_string(&b, unindent(row, indent(line)))
                strings.write_byte(&b, '\n')
            }
            append(&blocks, Block{kind=.Code, text=strings.to_string(b), info=unescape(trim(s[n:]))})
            continue
        }
        if stop, ok := html_block(s, false); ok {
            start := i
            for i < len(lines) {
                if stop == "" && trim(lines[i]) == "" { break }
                i += 1
                if stop != "" && strings.contains(strings.to_lower(lines[i-1]), stop) { break }
            }
            append(&blocks, Block{kind=.HTML, text=strings.join(lines[start:i], "\n")})
            continue
        }
        if level, title := heading(s); level > 0 {
            append(&blocks, Block{kind=.Heading, number=level, text=title})
            i += 1
            continue
        }
        if rule(s) { append(&blocks, Block{kind=.Rule}); i += 1; continue }
        if s[0] == '>' {
            body: [dynamic]string
            for i < len(lines) {
                tail := left(lines[i])
                if starts(tail, ">") && indent(lines[i]) < 4 {
                    append(&body, unindent(tail[1:], 1))
                } else if trim(body[len(body)-1]) != "" && !interrupts(lines[i]) {
                    append(&body, lines[i])
                } else { break }
                i += 1
            }
            append(&blocks, Block{kind=.Quote, children=parse_blocks(doc, body[:], depth+1)})
            continue
        }
        if n := parse_definition(doc, lines[i:], depth); n > 0 { i += n; continue }
        if list_marker(line).bullet != 0 {
            list, consumed := parse_list(doc, lines[i:], depth)
            append(&blocks, list)
            i += consumed
            continue
        }
        if table, n := parse_table(lines[i:]); n > 0 {
            append(&blocks, table)
            i += n
            continue
        }
        para := Block{kind=.Paragraph}
        parts: [dynamic]string
        append(&parts, left(line))
        i += 1
        for i < len(lines) && trim(lines[i]) != "" {
            row := trim(lines[i])
            if indent(lines[i]) < 4 && (row[0] == '=' || row[0] == '-') && run_length(row, row[0]) == len(row) {
                para.kind = .Heading
                para.number = 1 if row[0] == '=' else 2
                i += 1
                break
            }
            if interrupts(lines[i]) { break }
            append(&parts, left(lines[i]))
            i += 1
        }
        para.text = trim(strings.join(parts[:], "\n"))
        append(&blocks, para)
    }
    return blocks[:]
}
