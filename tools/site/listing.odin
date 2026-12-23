package main

import "core:encoding/entity"
import "core:strconv"
import "core:strings"

Archive :: struct {
	title: string,
	posts: [dynamic]Post,
}

month_name :: proc(period: string) -> string {
	months := [12]string {
		"January",
		"February",
		"March",
		"April",
		"May",
		"June",
		"July",
		"August",
		"September",
		"October",
		"November",
		"December",
	}
	m, _ := strconv.parse_int(period[5:7])
	return months[m - 1]
}

Topic :: struct {
	title: string,
	tags:  []string,
}
curated_topics :: proc() -> []Topic {
	@(static, rodata)
	topics := []Topic {
		{
			"Local AI and on-premises infrastructure",
			[]string{"local-ai", "on-prem", "quantisation", "sqlite"},
		},
		{
			"AI engineering",
			[]string{"ai-engineering", "llm", "rag", "prompt-engineering", "agents", "evaluation"},
		},
		{
			"Machine learning",
			[]string{"machine-learning", "neural-network", "interpretability", "mlops"},
		},
		{
			"Data science",
			[]string{"data-science", "data-processing", "statistics", "data-modeling"},
		},
		{
			"Tools and languages",
			[]string{"toolchain", "odin", "rust", "go", "deno", "typescript", "python"},
		},
		{
			"Software design",
			[]string {
				"design-principles",
				"code-quality",
				"testing",
				"minimal",
				"software-minimalism",
				"best-practices",
			},
		},
		{
			"Work and learning",
			[]string {
				"company-culture",
				"remote-work",
				"productivity",
				"learning",
				"career",
				"onboarding",
				"decision-making",
			},
		},
	}
	return topics
}

topic_archives_for :: proc(posts: []Post) -> [dynamic]Archive {
	topics: [dynamic]Archive
	for topic in curated_topics() {
		a := Archive {
			title = topic.title,
		}
		for p in posts {
			selected := false
			for tag in p.tags {for wanted in topic.tags {if tag == wanted {selected = true; break}}}
			if selected {append(&a.posts, p)}
		}
		if len(a.posts) > 0 {append(&topics, a)}
	}
	return topics
}

// Extract visible article text once at build time. Decode entities after removing
// markup to retain escaped code such as &lt;tag&gt;. Inline tags do not
// split words, while block boundaries become whitespace.
visible_text :: proc(html: string) -> string {
	b := strings.builder_make()
	scanner := HTML_Scanner {
		source = html,
	}
	defer delete(scanner.elements)
	for {
		token, ok := html_next(&scanner)
		if !ok {break}
		if token.name == "" {strings.write_string(&b, token.text); continue}
		switch token.name {
		case "p",
		     "div",
		     "h1",
		     "h2",
		     "h3",
		     "h4",
		     "h5",
		     "h6",
		     "li",
		     "pre",
		     "br",
		     "tr",
		     "td",
		     "th",
		     "section",
		     "blockquote":
			strings.write_byte(&b, ' ')
		}
	}
	decoded, _, _ := entity.unescape_html(strings.to_string(b))
	return strings.join(strings.fields(decoded), " ")
}
