package ssg

import "core:fmt"
import "core:strings"

cells :: proc(line: string) -> []string {
    row := strings.trim_prefix(trim(line), "|")
    fields: [dynamic]string
    start := 0
    for i := 0; i <= len(row); i += 1 {
        if i < len(row) {
            if row[i] == '\\' && i+1 < len(row) { i += 1; continue }
            if row[i] != '|' { continue }
        } else if start == i { break }
        value, _ := strings.replace_all(trim(row[start:i]), "\\|", "|")
        append(&fields, value)
        start = i+1
    }
    return fields[:]
}

parse_table :: proc(lines: []string) -> (Block, int) {
    if len(lines) < 2 || !has(lines[0], '|') || !has(lines[1], '-') { return {}, 0 }
    header := cells(lines[0])
    delimiter := cells(lines[1])
    if len(header) == 0 || len(header) != len(delimiter) { return {}, 0 }
    align := make([]string, len(header))
    for col, i in delimiter {
        middle := strings.trim_suffix(strings.trim_prefix(col, ":"), ":")
        if middle == "" || run_length(middle, '-') != len(middle) { return {}, 0 }
        if starts(col, ":") {
            align[i] = "center" if strings.has_suffix(col, ":") else "left"
        } else if strings.has_suffix(col, ":") { align[i] = "right" }
    }
    rows: [dynamic][]string
    append(&rows, header)
    i := 2
    for i < len(lines) && !interrupts(lines[i]) && trim(lines[i]) != "" {
        append(&rows, cells(lines[i]))
        i += 1
    }
    return Block{kind=.Table, align=align, rows=rows[:]}, i
}

render_table :: proc(doc: ^Document, out: ^strings.Builder, table: Block, notes: bool) {
    strings.write_string(out, "<table>\n<thead>\n")
    for row, i in table.rows {
        tag := "th" if i == 0 else "td"
        if i == 1 { strings.write_string(out, "<tbody>\n") }
        strings.write_string(out, "<tr>\n")
        for align, j in table.align {
            fmt.sbprintf(out, "<%s", tag)
            if align != "" { fmt.sbprintf(out, " align=\"%s\"", align) }
            strings.write_byte(out, '>')
            if j < len(row) { render_inline(doc, out, row[j], notes, true) }
            fmt.sbprintf(out, "</%s>\n", tag)
        }
        strings.write_string(out, "</tr>\n")
        if i == 0 { strings.write_string(out, "</thead>\n") }
    }
    if len(table.rows) > 1 { strings.write_string(out, "</tbody>\n") }
    strings.write_string(out, "</table>\n")
}
