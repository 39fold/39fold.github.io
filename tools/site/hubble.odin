package main

import "core:encoding/json"
import "core:fmt"
import "core:strings"

// Keep published bookmarks inside their new targets so CSS can still open
// the article and the selected wiki page without JavaScript.
hubble_bookmarks :: proc(article: string) -> string {
	scanner := HTML_Scanner {
		source = article,
	}
	defer delete(scanner.elements)
	b := strings.builder_make()
	offset := 0
	for {
		token, ok := html_next(&scanner)
		if !ok {break}
		if token.closing || token.name == "" {continue}
		id, found := html_attribute(token, "id")
		if !found {continue}
		// The "Inside Rebraid" heading also contains the name in its slug.
		legacy := replace(id, "rebraid", "sourcegrove")
		strings.write_string(&b, article[offset:token.end])
		fmt.sbprintf(&b, `<span id="%s"></span>`, escape(legacy))
		offset = token.end
	}
	strings.write_string(&b, article[offset:])
	return strings.to_string(b)
}

// Keep one copy of each lead. A reader can follow it from either end.
Hubble_Notebook :: struct {
	pages: []struct {
		title, source, url, text: string,
		dot:                      [2]f64,
	},
	leads: []struct {
		a, b, note: string,
	},
}

hubble_article :: proc(content: string) -> string {
	data := read("content/pages/hubble.json")
	book: Hubble_Notebook
	check(json.unmarshal(transmute([]byte)data, &book) == nil, "Invalid Hubble notebook")
	// Dot centres are percentages of the captured graph, measured in Rebraid.
	links := strings.builder_make()
	for p in book.pages {
		x, y := p.dot[0], p.dot[1]
		check(x > 0 && x < 100 && y > 0 && y < 100, concat("Invalid graph position for ", p.title))
		fmt.sbprintf(
			&links,
			`<a href="#%s" aria-label="%s" style="left:%.2f%%;top:%.2f%%"></a>`,
			slug(p.title),
			escape(p.title),
			x,
			y,
		)
	}
	out := strings.builder_make()
	strings.write_string(
		&out,
		`<section class="notebook" aria-label="Hubble reading notes">
<details><summary>Browse all the wiki pages</summary><ul>`,
	)
	for p in book.pages {
		fmt.sbprintf(&out, `<li><a href="#%s">%s</a></li>`, slug(p.title), escape(p.title))
	}
	strings.write_string(&out, "</ul></details>")
	for p in book.pages {
		check(strings.has_prefix(p.url, "https://"), concat("Missing source for ", p.title))
		fmt.sbprintf(
			&out,
			`<section class="wiki-page" id="%s" tabindex="-1">
<h3>%s</h3><p>%s</p><a href="%s">%s ↗</a>
<h4>Saved connections</h4><ul>`,
			slug(p.title),
			escape(p.title),
			escape(p.text),
			escape(p.url),
			escape(p.source),
		)
		for lead in book.leads {
			if p.title != lead.a && p.title != lead.b {continue}
			other := lead.b if p.title == lead.a else lead.a
			fmt.sbprintf(
				&out,
				`<li><a href="#%s">%s →</a><p>%s</p></li>`,
				slug(other),
				escape(other),
				escape(lead.note),
			)
		}
		strings.write_string(
			&out,
			`</ul><a href="#explore-the-wiki">↑ Browse the wiki</a></section>`,
		)
	}
	strings.write_string(&out, "</section>")
	with_map := replace(content, "<!-- HUBBLE LINKS -->", strings.to_string(links))
	return replace(with_map, "<!-- HUBBLE -->", strings.to_string(out))
}
