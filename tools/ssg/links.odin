package ssg

import "core:encoding/entity"
import "core:strings"

Destination :: struct { url, title: string }

has :: proc(s: string, c: byte) -> bool { return strings.index_byte(s, c) >= 0 }
space :: proc(c: byte) -> bool { return c == ' ' || c == '\t' || c == '\n' }
digit :: proc(c: byte) -> bool { return c >= '0' && c <= '9' }
letter :: proc(c: byte) -> bool { return c >= 'A' && c <= 'Z' || c >= 'a' && c <= 'z' }
punct :: proc(c: byte) -> bool { return c > ' ' && c < 127 && !letter(c) && !digit(c) }

label_key :: proc(s: string) -> string {
    return strings.to_lower(strings.join(strings.fields(s), " "))
}

// Only complete character references are decoded in Markdown text.
character :: proc(s: string) -> (string, int) {
    end := strings.index_byte(s[:min(len(s), 34)], ';')
    if end < 2 { return "", 0 }
    name := s[1:end]
    if name == "#x" || name == "#X" { return "", 0 }
    decoded, count, ok := entity.xml_decode_entity(name)
    if !ok { return "", 0 }
    b := strings.builder_make()
    for c in decoded[:count] {
        strings.write_rune(&b, '\ufffd' if c == 0 else c)
    }
    return strings.to_string(b), end+1
}

unescape :: proc(s: string) -> string {
    if !strings.contains_any(s, "\\&") { return s }
    b := strings.builder_make()
    for i := 0; i < len(s); {
        if s[i] == '\\' && i+1 < len(s) && punct(s[i+1]) { i += 1 }
        else if s[i] == '&' {
            if decoded, n := character(s[i:]); n > 0 {
                strings.write_string(&b, decoded)
                i += n
                continue
            }
        }
        strings.write_byte(&b, s[i])
        i += 1
    }
    return strings.to_string(b)
}

// Inline destinations end at the matching parenthesis, definitions at EOL.
destination :: proc(s: string, inline_link: bool) -> (Destination, int, bool) {
    i := 0
    for i < len(s) && space(s[i]) { i += 1 }
    start := i
    d: Destination
    if i < len(s) && s[i] == '<' {
        i += 1
        for i < len(s) && s[i] != '>' {
            if s[i] == '\n' || s[i] == '<' { return {}, 0, false }
            if s[i] == '\\' && i+1 < len(s) { i += 1 }
            i += 1
        }
        if i == len(s) { return {}, 0, false }
        d.url = unescape(s[start+1:i])
        i += 1
    } else {
        level := 0
        for i < len(s) && !space(s[i]) {
            if s[i] == '(' { level += 1 }
            if s[i] == ')' {
                if level == 0 { break }
                level -= 1
            }
            if s[i] == '\\' && i+1 < len(s) && punct(s[i+1]) { i += 1 }
            i += 1
        }
        if level != 0 || (!inline_link && start == i) { return {}, 0, false }
        d.url = unescape(s[start:i])
    }
    end := i
    for i < len(s) && space(s[i]) { i += 1 }
    if i > end && i < len(s) && has("\"'(", s[i]) {
        closer := s[i]
        if closer == '(' { closer = ')' }
        i += 1
        start = i
        for i < len(s) && s[i] != closer {
            if s[i] == '\\' && i+1 < len(s) { i += 1 }
            i += 1
        }
        if i == len(s) { return {}, 0, false }
        d.title = unescape(s[start:i])
        i += 1
        for i < len(s) && space(s[i]) { i += 1 }
    }
    if inline_link { return d, i+1, i < len(s) && s[i] == ')' }
    return d, i, i == len(s)
}

tag_length :: proc(s: string) -> int {
    if len(s) < 3 || s[0] != '<' { return 0 }
    if starts(s, "<!--") {
        if n := strings.index(s[4:], "-->"); n >= 0 { return n+7 }
        return 0
    }
    i := 1
    if s[i] == '/' { i += 1 }
    if !letter(s[i]) && s[i] != '!' && s[i] != '?' { return 0 }
    i += 1
    for i < len(s) && (letter(s[i]) || digit(s[i]) || s[i] == '-') { i += 1 }
    if i == len(s) || (!space(s[i]) && !has("/>", s[i])) { return 0 }
    quote: byte
    for ; i < len(s); i += 1 {
        if quote != 0 {
            if s[i] == quote { quote = 0 }
        } else if s[i] == '>' { return i+1 }
        else if s[i] == '<' { return 0 }
        else if s[i] == '"' || s[i] == '\'' { quote = s[i] }
    }
    return 0
}

email_length :: proc(s: string) -> int {
    i := 0
    for i < len(s) && (letter(s[i]) || digit(s[i]) || has(".+_-", s[i])) { i += 1 }
    if i == 0 || i == len(s) || s[i] != '@' { return 0 }
    start := i+1
    i = start
    for i < len(s) && (letter(s[i]) || digit(s[i]) || has(".-", s[i])) { i += 1 }
    for i > start && s[i-1] == '.' { i -= 1 }
    if strings.index_byte(s[start:i], '.') <= 0 || s[i-1] == '-' { return 0 }
    return i
}

autolink :: proc(s: string) -> (text, url: string, size: int) {
    if starts(s, "<") {
        end := strings.index_any(s, " \t\n>")
        if end <= 1 || s[end] != '>' { return }
        addr := s[1:end]
        if email_length(addr) == len(addr) { return addr, strings.concatenate({"mailto:", addr}), end+1 }
        colon := strings.index_byte(addr, ':')
        if colon < 2 || colon > 32 || !letter(addr[0]) { return }
        for c in transmute([]byte)addr[:colon] {
            if !letter(c) && !digit(c) && !has("+.-", c) { return }
        }
        return addr, addr, end+1
    }
    www := starts(s, "www.")
    if !www && !starts(s, "https://") && !starts(s, "http://") && !starts(s, "ftp://") {
        if n := email_length(s); n > 0 { return s[:n], strings.concatenate({"mailto:", s[:n]}), n }
        return
    }
    i, depth := 0, 0
    for i < len(s) && !space(s[i]) && !has("<>", s[i]) {
        if s[i] == '(' { depth += 1 }
        if s[i] == ')' { depth -= 1 }
        i += 1
    }
    for i > 0 {
        if s[i-1] == ')' && depth < 0 { depth += 1 }
        else if !has("?!.,:*_~'\";", s[i-1]) { break }
        i -= 1
    }
    if www {
        if i <= 4 || !has(s[4:i], '.') { return }
        return s[:i], strings.concatenate({"http://", s[:i]}), i
    }
    if i <= strings.index(s, "://")+3 { return }
    return s[:i], s[:i], i
}
