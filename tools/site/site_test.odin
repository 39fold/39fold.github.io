package main

import "core:testing"
import "core:mem/virtual"
import "core:strings"
import "core:sync"
import "core:thread"
import "../ssg"

@(test)
metadata_and_calendar :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    d:=front_matter("---\ntitle: \"A useful: post\"\ndate: 2024-02-29\nlayout: post\ntags: [\n odin,\n blog,\n]\n---\nBody", "fixture.md")
    testing.expect_value(t,d.title,"A useful: post")
    testing.expect_value(t,d.body,"Body")
    testing.expect_value(t,len(d.tags),2)
    testing.expect(t,valid_date(d.date))
    testing.expect(t,!valid_date("2025-02-29") && !valid_date("2024-13-01") && !valid_date("2024-00-00"))
}
@(test)
metadata_wrapped_tag_list :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    d:=front_matter("---\ntags:\n\n  # Formatter-wrapped flow list\n  [\n    odin,\n    tools,\n  ]\n---\nBody", "wrapped.md")
    testing.expect_value(t,len(d.tags),2)
    testing.expect_value(t,d.tags[0],"odin")
    testing.expect_value(t,d.tags[1],"tools")
    testing.expect_value(t,d.body,"Body")
}

@(test)
markdown_compatibility :: proc(t:^testing.T) {
    defer normalizations=nil
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    html:=markdown("# Café, World!\n\n## Repeated\n\n## Repeated\n\nA wrapped\nparagraph.\n\nBreak.  \nNext.\n\n| A | B |\n| --- | --- |\n| One | Two |\n\nA note[^2], again[^2].\n\n[^2]: First line.\n\n    Another paragraph.\n\n<div>Author HTML</div>\n\n```odin\nx < y\n```\n")
    for expected in ([]string{"id=\"cafe-world\"","id=\"repeated-2\"","<table>","id=\"footnote-2\"","id=\"footnote-ref-2-2\"","Another paragraph.","<div>Author HTML</div>","language-odin","x &lt; y"}) { testing.expect(t,strings.contains(html,expected),expected) }
    testing.expect(t,!strings.contains(html,"wrapped<br"))
    testing.expect(t,strings.contains(html,"Break.<br"))
    testing.expect(t,!strings.contains(markdown("Plain -- words"),"–"))
}
@(test)
markdown_renderer_extensions :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    source := "A note[^a], another[^b], and again[^a].\n\n" +
        "| A | B |\n| --- | --- |\n| ~~Old~~ | Note[^b] |\n\n" +
        "- [x] Done\n- [ ] Pending\n\n" +
        "[^a]: First paragraph.\n\n    Second paragraph.\n\n[^b]: Another note.\n"
    html := ssg.render_html(&arena, source)
    for expected in ([]string{"<table>", "<del>Old</del>", "type=\"checkbox\"", "checked=\"\"",
            "id=\"footnote-a\"", "id=\"footnote-b\"", "id=\"footnote-ref-a-2\"",
            "id=\"footnote-ref-b-2\"", "Second paragraph.", "Another note."}) {
        testing.expect(t,strings.contains(html,expected),expected)
    }
    testing.expect_value(t,len(strings.split(html,"<section class=\"footnotes\"")),1)
    testing.expect_value(t,len(strings.split(html,"<span class=\"sidenote\"")),3)
    testing.expect_value(t,len(strings.split(html,"id=\"footnote-label\"")),2)
}

@(test)
markdown_parallel_parsers :: proc(t:^testing.T) {
    State :: struct {
        barrier: sync.Barrier,
        passed: [8]bool,
    }
    state: State
    workers: [8]^thread.Thread
    sync.barrier_init(&state.barrier, len(workers))
    for &worker, i in workers {
        worker = thread.create(proc(worker: ^thread.Thread) {
            state := cast(^State)worker.data
            arena: virtual.Arena
            defer virtual.arena_destroy(&arena)
            context.allocator = virtual.arena_allocator(&arena)
            // Concurrent first use must not register cmark's global flags twice.
            sync.barrier_wait(&state.barrier)
            passed := true
            for _ in 0..<16 {
                html := ssg.render_html(&arena, "| A | B |\n| --- | --- |\n| ~~Old~~ | New |\n\n" +
                    "- [x] Done\n\nhttps://example.org\n\nA note[^a].\n\n[^a]: Note body.\n")
                for expected in ([]string{"<table>", "<del>Old</del>", "type=\"checkbox\"", "checked=\"\"",
                        "href=\"https://example.org\"", "id=\"footnote-ref-a\"", "Note body."}) {
                    passed = passed && strings.contains(html, expected)
                }
            }
            state.passed[worker.user_index] = passed
        })
        assert(worker != nil, "cannot create Markdown test worker")
        worker.data = &state
        worker.user_index = i
        thread.start(worker)
    }
    for worker in workers { thread.join(worker); thread.destroy(worker) }
    for passed in state.passed { testing.expect(t, passed, "concurrent Markdown rendering") }
}
@(test)
margin_notes_preserve_literal_syntax :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    source := "Literal `[^a]` and \\[^a].\\\n" +
        "A real note[^a] and again[^a].\n\n```text\n[^a]: literal code\n```\n\n" +
        "[^a]: First line with `x < y` and [a link](https://example.org).\n" +
        "    Continued in full.\n\n    Another paragraph.\n"
    html := ssg.render_html(&arena,source)
    for expected in ([]string{"<code>[^a]</code>", "[^a]: literal code", "id=\"footnote-ref-a\"",
            "id=\"footnote-ref-a-2\"", "id=\"sidenote-a-2\"", "x &lt; y", "Continued in full.",
            "Another paragraph.", "href=\"https://example.org\"", "sidenote-p"}) {
        testing.expect(t,strings.contains(html,expected),expected)
    }
    testing.expect_value(t,len(strings.split(html,"class=\"sidenote-number\"")),3)
    testing.expect_value(t,len(strings.split(html,"Another paragraph.")),2)
}
@(test)
contents_links :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    headings := "<h2 id=\"café\">Café &amp; <em>data</em></h2><p>Body.</p>" +
        "<h3 id=\"repeated\">Repeated</h3><h3 id=\"repeated-2\">Repeated</h3>" +
        "<pre><code>&lt;h2 id=\"fake\"&gt;Not a heading&lt;/h2&gt;</code></pre>" +
        "<h2 id=\"end\">End</h2>"
    contents := table_of_contents(headings)
    for expected in ([]string{"<details", "href=\"#café\"", "Café &amp; data", "href=\"#repeated-2\"", "href=\"#end\""}) {
        testing.expect(t,strings.contains(contents,expected),expected)
    }
    testing.expect(t,!strings.contains(contents,"#fake"))
    testing.expect_value(t,table_of_contents("<h2 id=\"short\">Short</h2>"),"")
}

@(test)
contents_ignore_inactive_html :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    inactive := `<!-- <h2 id="comment">Draft</h2><a href="/missing.html">Hidden</a> -->
        <script>const example = '<h2 id="script">Script</h2></scripted>'; </script>
        <style>.example::after { content: '<h2 id="style">Style</h2>'; }</style>
        <template><h2 id="template">Template</h2><template><h2 id="nested">Nested</h2></template>
          <script>const example = '</template><h2 id="nested-script">Hidden</h2>';</script>
        </template>
        <textarea><h2 id="textarea">Example markup</h2></textarea>
        <div title='<h2 id="attribute">Attribute text</h2>'></div>`
    headings := `<H2 data-id="decoy" ID = 'café'>Café</H2>
        <h2 id='a&amp;b'>One<!-- hidden --><template>Invisible</template> visible</h2>
        <h3 id="cpu%20#">CPU</h3><h2 id=end>End</h2>`
    html := concat(inactive,headings)
    contents := table_of_contents(html)
    for expected in ([]string{"href=\"#café\"", "href=\"#a%26b\"", "One visible", "href=\"#cpu%2520%23\"", "href=\"#end\""}) {
        testing.expect(t,strings.contains(contents,expected),expected)
    }
    testing.expect_value(t,len(attributes(contents,"href")),4)
    for absent in ([]string{"comment", "script", "style", "template", "nested", "nested-script", "textarea", "attribute", "decoy"}) {
        testing.expect(t,!html_has_id(html,absent),absent)
    }
    testing.expect_value(t,len(attributes(inactive,"href")),0)
    testing.expect_value(t,table_of_contents(concat(inactive,"<h2 id=one>One</h2><h2 id=two>Two</h2><h2 id=three>Three</h2>")),"")
    for id in ([]string{"café", "a&b", "cpu%20#", "end"}) {
        _, fragment, _ := resolve_link("/posts/fixture.html",fragment_href(id))
        testing.expect_value(t,fragment,id)
        testing.expect(t,html_has_id(html,fragment),id)
    }
}

@(test)
inline_svg_preserves_following_content :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    svg := `<svg xmlns="http://www.w3.org/2000/svg"><style/><title/><script/>
        <g id="chart"><svg><style/></svg><path id="curve" d="M0 0"/></g>
        <foreignObject><div xmlns="http://www.w3.org/1999/xhtml">
          <script>const example = '<h2 id="example">Not a heading</h2>';</script>
          <p id="caption">Chart caption.</p>
        </div></foreignObject>
        <style><![CDATA[/* <h2 id="css-example">Not a heading</h2> */]]></style>
      </svg>`
    headings := `<h2 id="after">After</h2><h2 id="two">Two</h2><h3 id="three">Three</h3><h2 id="four">Four</h2>`
    html := concat(svg,headings)
    for id in ([]string{"chart", "curve", "caption", "after", "two", "three", "four"}) {
        testing.expect(t,html_has_id(html,id),id)
    }
    for id in ([]string{"example", "css-example"}) { testing.expect(t,!html_has_id(html,id),id) }
    testing.expect(t,strings.contains(visible_text(html),"After Two Three Four"))
    testing.expect_value(t,len(attributes(table_of_contents(html),"href")),4)
    // Exercise the article renderer too: author HTML and later Markdown coexist.
    rendered := ssg.render_html(&arena,"<svg><style/></svg>\n\n## After\n\nVisible writing.\n")
    testing.expect(t,strings.contains(rendered,"<svg><style/></svg>"))
    testing.expect(t,html_has_id(rendered,"heading-2-1"))
    testing.expect(t,strings.contains(visible_text(rendered),"Visible writing."))
}

@(test)
noscript_links_follow_scripting_mode :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    html := `<noscript><h2 id="fallback">Fallback only</h2><a href="#fallback">Fallback link</a></noscript>
        <h2 id="one">One</h2><h2 id="two">Two</h2><h2 id="three">Three</h2><h2 id="four">Four</h2>`
    testing.expect(t,!html_has_id(html,"fallback"))
    testing.expect(t,html_has_id(html,"fallback",true))
    testing.expect_value(t,len(attributes(html,"href")),0)
    testing.expect_value(t,len(attributes(html,"href",true)),1)
    contents := table_of_contents(html)
    testing.expect_value(t,len(attributes(contents,"href")),4)
    testing.expect(t,!strings.contains(contents,"#fallback"))
    testing.expect(t,!strings.contains(visible_text(html),"Fallback"))
    for id in ([]string{"one", "two", "three", "four"}) {
        testing.expect(t,html_has_id(html,id) && html_has_id(html,id,true),id)
    }
    // An HTML self-closing slash must not stop script contents being raw text.
    script := `<script/>const example = '<h2 id="fake">Hidden</h2>';</script><h2 id="real">Real</h2>`
    testing.expect(t,!html_has_id(script,"fake") && html_has_id(script,"real"))
}

@(test)
topic_membership :: proc(t:^testing.T) {
    arena:virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator=virtual.arena_allocator(&arena)
    posts := []Post{
        {title="Newest & best",url="/posts/new.html",tags=[]string{"llm","evaluation"}},
        {title="Middle",url="/posts/middle.html",tags=[]string{"learning"}},
        {title="Oldest",url="/posts/old.html",tags=[]string{"unclassified"}},
    }
    topics := topic_archives_for(posts)
    testing.expect_value(t,len(topics),2)
    testing.expect_value(t,topics[0].title,"AI engineering")
    testing.expect_value(t,len(topics[0].posts),1)
    testing.expect_value(t,topics[1].posts[0].title,"Middle")
}

@(test)
single_document_links :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    p := Post{url="/posts/first.html", content=`<h2 id="intro">Intro</h2>
        <a id="ref" href='#intro'>Here</a><a href="second.html#intro">Next</a>
        <a href="https://example.org/#intro">Elsewhere</a>
        <code>id="intro" href="#intro"</code><img src="https://example.org/a.png" alt="A &amp; B">`}
    result := single_content(p)
    for expected in ([]string{
        `<h3 id="note-first:intro">Intro</h3>`, `id="note-first:ref" href='#note-first%3Aintro'`,
        `href="#note-second%3Aintro"`, `href="https://example.org/#intro"`,
        `<code>id="intro" href="#intro"</code>A &amp; B`,
    }) { testing.expect(t, strings.contains(result, expected), expected) }
    testing.expect(t, !strings.contains(result, "<img"))
}

@(test)
vault_assembly :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    svg := vault_svg()
    testing.expect_value(t, strings.count(svg, `class="vault-rib`), 78)
    testing.expect_value(t, strings.count(svg, `class="vault-rib vault-key"`), 1)
    for marker in ([]string{"<script", "<video", "src=", "<!-- VAULT", "<!-- RIBS"}) {
        testing.expect(t, !strings.contains(svg, marker), marker)
    }
    offline := single_content(Post{url="/about.html", content=svg})
    testing.expect(t, strings.contains(offline, `id="about:vault-interior"`))
    testing.expect(t, strings.contains(offline, `fill="url(#about:vault-interior)"`))
    testing.expect_value(t, strings.count(offline, `class="vault-rib`), 78)
}

@(test)
portfolio_navigation :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    home := home_content()
    testing.expect(t, strings.contains(home, `id="work"`))
    testing.expect(t, strings.contains(home, `href="/about.html"`))
    testing.expect(t, strings.contains(home, `href="/notes.html"`))
    testing.expect(t, !strings.contains(home, "data-search"))
    path, fragment, local := resolve_link("/about.html", "/#work")
    testing.expect(t, local && path == "/index.html" && fragment == "work")
    testing.expect_value(t, single_id(path, fragment), "work")
    offline := single_content(Post{url="/index.html", content=home_content()})
    for expected in ([]string{`<h1>`, `id="work"`, `href="#work"`, `href="#index"`, `href="#about"`}) {
        testing.expect(t, strings.contains(offline, expected), expected)
    }
    testing.expect(t, !strings.contains(offline, `href="/`))
}

@(test)
embedded_image :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    p := Post{url="/posts/example.html", content=`<img src="/images/Go%20language%20spec.png" alt="Go &amp; Odin" />`}
    html := single_content(p)
    testing.expect(t, strings.has_prefix(html, `<img loading="lazy" src="data:image/png;base64,iVBORw0KGgo`))
    testing.expect(t, strings.contains(html, `alt="Go &amp; Odin" width="1228" height="845"`))
}

@(test)
single_page_article_targets :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    index := single_index([]Post{
        {title="A & B", date="2026-12-19", url="/posts/a.html", content="<p>Text</p>"},
        {title="Older", date="2025-01-01", url="/posts/b.html", content="<p>Older</p>"},
    })
    for expected in ([]string{`id="y2026"`, `href="#y2025"`, `href="#note-a"`, "A &amp; B", "2 notes"}) {
        testing.expect(t, strings.contains(index, expected), expected)
    }
    p := Post{url="/posts/b.html", content=`<a href="/posts/a.html#what-is-it">A</a><a href="/about.html">About</a>`}
    testing.expect_value(t, single_content(p), `<a href="#note-a%3Awhat-is-it">A</a><a href="#about">About</a>`)
}
