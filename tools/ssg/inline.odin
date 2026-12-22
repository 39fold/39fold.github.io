package ssg

import "core:strings"
import "core:unicode"
import "core:unicode/utf8"

Inline :: struct {
    kind: enum {Text, HTML, Code, Soft, Hard, Link, Image, Marker, Reference},
    text: string,
    target: Destination,
    children: []Inline,
    reference: int,
    // A run may close one span and open another, or leave literal markers.
    opening, closing: string,
    can_close: bool,
}

code_span :: proc(s: string) -> (string, int) {
    width := run_length(s, '`')
    for i := width; i < len(s); {
        offset := strings.index_byte(s[i:], '`')
        if offset < 0 { break }
        i += offset
        n := run_length(s[i:], '`')
        if n == width {
            body, _ := strings.replace_all(s[width:i], "\n", " ")
            if starts(body, " ") && strings.has_suffix(body, " ") && strings.trim(body, " ") != "" {
                body = body[1:len(body)-1]
            }
            return body, i+n
        }
        i += n
    }
    return "", width
}

bracket_end :: proc(s: string) -> int {
    depth := 1
    for i := 1; i < len(s); i += 1 {
        switch s[i] {
        case '\\': i += 1
        case '`':
            _, n := code_span(s[i:])
            i += n-1
        case '[': depth += 1
        case ']':
            depth -= 1
            if depth == 0 { return i }
        }
    }
    return -1
}

link_target :: proc(doc: ^Document, label, tail: string) -> (Destination, int, bool) {
    if starts(tail, "(") {
        if d, n, ok := destination(tail[1:], true); ok { return d, n+1, true }
    }
    if len(doc.links) == 0 { return {}, 0, false }
    key, size := label, 0
    if starts(tail, "[") {
        if n := bracket_end(tail); n > 0 {
            if n > 1 { key = tail[1:n] }
            size = n+1
        }
    }
    d, ok := doc.links[label_key(key)]
    return d, size, ok
}

flanking :: proc(s: string, i, n: int) -> (bool, bool) {
    prev, next := rune(' '), rune(' ')
    if i > 0 { prev, _ = utf8.decode_last_rune(s[:i]) }
    if i+n < len(s) { next, _ = utf8.decode_rune(s[i+n:]) }
    lp := unicode.is_punct(prev) || unicode.is_symbol(prev)
    rp := unicode.is_punct(next) || unicode.is_symbol(next)
    open := !unicode.is_space(next) && (!rp || lp || unicode.is_space(prev))
    close := !unicode.is_space(prev) && (!lp || rp || unicode.is_space(next))
    if s[i] == '_' { return open && (!close || lp), close && (!open || rp) }
    return open, close
}

// Match delimiters inside-out. Discard any unmatched openers inside a
// completed span so markup cannot cross a link or another emphasis span.
match_marker :: proc(tokens: []Inline, stack: ^[dynamic]int, open, close: bool) {
    index := len(tokens)-1
    tail := &tokens[index]
    c := tail.text[0]
    if c == '~' && len(tail.text) > 2 { return }
    tail.can_close = close
    for k := len(stack^)-1; close && k >= 0 && len(tail.text) > 0; k -= 1 {
        head := &tokens[stack^[k]]
        if head.text[0] != c { continue }
        a, b := len(head.text), len(tail.text)
        if c == '~' && a != b { continue }
        if c != '~' && (open || head.can_close) && (a+b)%3 == 0 && (a%3 != 0 || b%3 != 0) { continue }
        resize(stack, k+1)
        for len(head.text) > 0 && len(tail.text) > 0 {
            n := min(2, len(head.text), len(tail.text))
            start, end := "<em>", "</em>"
            if c == '~' { start, end = "<del>", "</del>" }
            else if n == 2 { start, end = "<strong>", "</strong>" }
            head.opening = strings.concatenate({start, head.opening})
            tail.closing = strings.concatenate({tail.closing, end})
            head.text = head.text[n:]
            tail.text = tail.text[n:]
        }
        if len(head.text) == 0 { pop(stack) }
    }
    if open && len(tail.text) > 0 { append(stack, index) }
}

parse_inline :: proc(doc: ^Document, s: string, refs: ^[dynamic]Reference, allow_links := true, depth := 0) -> []Inline {
    tokens: [dynamic]Inline
    stack: [dynamic]int
    begin := 0
    for i := 0; i < len(s); {
        c := s[i]
        token: Inline
        consumed := 0
        end := i
        switch c {
        case '\\':
            if i+1 < len(s) {
                if punct(s[i+1]) { token.text = s[i+1:i+2]; consumed = 2 }
                else if s[i+1] == '\n' { token.kind = .Hard; consumed = 2 }
            }
        case '\n':
            for end > begin && s[end-1] == ' ' { end -= 1 }
            token.kind = .Hard if i-end >= 2 else .Soft
            consumed = 1
        case '&': token.text, consumed = character(s[i:])
        case '`':
            token.text, consumed = code_span(s[i:])
            if token.text == "" { i += consumed; continue }
            token.kind = .Code
        case '*', '_', '~':
            consumed = run_length(s[i:], c)
            token.kind = .Marker
            token.text = s[i:i+consumed]
        case '[', '!':
            image := c == '!'
            first := i + (1 if image else 0)
            if first == len(s) || s[first] != '[' || depth >= 32 { break }
            n := bracket_end(s[first:])
            if n < 1 { break }
            label := s[first+1:first+n]
            after := first+n+1
            if !image && starts(label, "^") && refs != nil && allow_links {
                if note := doc.notes[label_key(label[1:])]; note != nil {
                    token.kind = .Reference
                    token.reference = add_reference(doc, refs, note)
                    consumed = after-i
                    break
                }
            }
            if image || allow_links {
                if d, size, ok := link_target(doc, label, s[after:]); ok {
                    token.kind = .Image if image else .Link
                    token.target = d
                    token.children = parse_inline(doc, label, nil, false, depth+1)
                    consumed = after-i+size
                }
            }
        case '<':
            if allow_links {
                token.text, token.target.url, consumed = autolink(s[i:])
                if consumed != 0 { token.kind = .Link; break }
            }
            if n := tag_length(s[i:]); n > 0 {
                token.kind, token.text, consumed = .HTML, s[i:i+n], n
            }
        case:
            if allow_links && (letter(c) || digit(c)) && (i == 0 || space(s[i-1]) || has("([*~_\"'", s[i-1])) {
                token.text, token.target.url, consumed = autolink(s[i:])
                if consumed > 0 { token.kind = .Link }
            }
        }
        if consumed == 0 { i += 1; continue }
        if begin < end { append(&tokens, Inline{text=s[begin:end]}) }
        append(&tokens, token)
        if token.kind == .Marker {
            open, close := flanking(s, i, consumed)
            match_marker(tokens[:], &stack, open, close)
        }
        i += consumed
        begin = i
    }
    if begin < len(s) { append(&tokens, Inline{text=s[begin:]}) }
    return tokens[:]
}

plain_text :: proc(tokens: []Inline, alt := false) -> string {
    b := strings.builder_make()
    for t in tokens {
        switch t.kind {
        case .Soft, .Hard: strings.write_byte(&b, ' ')
        case .Reference:
        case .HTML: if alt { strings.write_string(&b, t.text) }
        case .Text, .Code, .Marker, .Link, .Image:
            strings.write_string(&b, t.text)
            if len(t.children) > 0 { strings.write_string(&b, plain_text(t.children, alt)) }
        }
    }
    return strings.to_string(b)
}
