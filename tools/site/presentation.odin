package main

import "core:fmt"
import "core:strings"

// Escape reserved fragment characters while keeping Unicode headings readable.
fragment_href :: proc(id: string) -> string {
    b := strings.builder_make()
    strings.write_byte(&b, '#')
    hex := "0123456789ABCDEF"
    for c in transmute([]byte)id {
        if html_letter(c) || c >= '0' && c <= '9' || c >= 128 || c == '-' || c == '_' || c == '.' || c == '~' {
            strings.write_byte(&b,c)
        } else {
            strings.write_byte(&b,'%')
            strings.write_byte(&b,hex[c >> 4])
            strings.write_byte(&b,hex[c & 15])
        }
    }
    return strings.to_string(b)
}

// Links use the renderer's existing IDs, including repeated and Unicode headings.
table_of_contents :: proc(html: string) -> string {
    items := strings.builder_make()
    scanner := HTML_Scanner{source=html}
    defer delete(scanner.elements)
    heading: HTML_Token
    id := ""
    count := 0
    for {
        token, ok := html_next(&scanner)
        if !ok { break }
        if token.namespace != .HTML || token.name != "h2" && token.name != "h3" { continue }
        if !token.closing {
            heading = token
            id, _ = html_attribute(token, "id")
        } else if id != "" && token.name == heading.name {
            nested := ""
            if heading.name == "h3" { nested = " class=\"contents-subheading\"" }
            fmt.sbprintf(&items, "<li%s><a href=\"%s\">%s</a></li>", nested, escape(fragment_href(id)), escape(visible_text(html[heading.end:token.start])))
            count += 1
            id = ""
        }
    }
    if count < 4 { return "" }
    return fmt.aprintf("<details class=\"contents\"><summary>Contents</summary><nav aria-label=\"On this page\"><ol>%s</ol></nav></details>", strings.to_string(items))
}
