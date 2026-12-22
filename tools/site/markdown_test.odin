package main

import "core:mem/virtual"
import "core:strings"
import "core:testing"

@(test)
markdown_blocks :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)

    source := "A *formatted* title\r\n===\r\n\r\n## A formatted title ##\n\n" +
        "> First line\n> second line\n>\n> 3. three\n>    - inner\n> 4. four\n\n" +
        "----\n\n    <script>\n\n- one\n\n- two\n\n    continued\n\n" +
        "~~~odin extra\n# code\nx < y\n~~~~\n"
    expected := "<h1 id=\"a-formatted-title\">A <em>formatted</em> title</h1>\n" +
        "<h2 id=\"a-formatted-title-2\">A formatted title</h2>\n" +
        "<blockquote>\n<p>First line\nsecond line</p>\n" +
        "<ol start=\"3\">\n<li>three\n<ul>\n<li>inner</li>\n</ul>\n</li>\n<li>four</li>\n</ol>\n</blockquote>\n" +
        "<hr />\n<pre><code>&lt;script&gt;\n</code></pre>\n" +
        "<ul>\n<li>\n<p>one</p>\n</li>\n<li>\n<p>two</p>\n<p>continued</p>\n</li>\n</ul>\n" +
        "<pre><code class=\"language-odin\"># code\nx &lt; y\n</code></pre>\n"
    testing.expect_value(t, markdown(source), expected)
}

@(test)
markdown_links_and_escapes :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)

    source := "[A **link**][ref] and [Ref][]\n\n" +
        "![*A* & B](<figure 1.png> 'title')\n\n" +
        "https://example.org/a(b). <hello@example.org> www.example.org\n\n" +
        "a_b_c ***both*** \\*literal\\* & *text* &amp; &#x41; `` `x` ``\n\n" +
        "[ref]: https://example.org/a(b)?x=1&y=2 \"Go\"\n"
    html := markdown(source)
    testing.expect_value(t, strings.count(html, `href="https://example.org/a(b)?x=1&amp;y=2" title="Go"`), 2)
    for snippet in ([]string{
        `A <strong>link</strong></a>`, `<img src="figure%201.png" alt="A &amp; B" title="title" />`,
        `class="direct">https://example.org/a(b)</a>.`, `href="mailto:hello@example.org"`,
        `href="http://www.example.org"`, `a_b_c <em><strong>both</strong></em> *literal*`,
        "&amp; <em>text</em> &amp; A <code>`x`</code>",
    }) { testing.expect(t, strings.contains(html, snippet), snippet) }
}

@(test)
markdown_tables_and_definitions :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    html := markdown("Left | Centre | Right\n:--- | :---: | ---:\n" +
        "a\\|b | ~~gone~~ | note[^B]\n`x\\|y` | more\n\n" +
        "Next[^a] again[^b].\n\n[^a]: First definition\n[^b]: Second definition\n")
    for snippet in ([]string{
        `<td align="left">a|b</td>`, `<td align="center"><del>gone</del></td>`,
        `<td align="right"></td>`, `<code>x|y</code>`, `id="footnote-b"><span class="sidenote-mark">1`,
        `id="footnote-a"><span class="sidenote-mark">2`, `id="sidenote-b-2"`,
    }) { testing.expect(t, strings.contains(html, snippet), snippet) }
    testing.expect_value(t, strings.count(html, "Second definition"), 2)
    testing.expect_value(t, markdown("[^a] [ref]"), "<p>[^a] [ref]</p>\n")
}

@(test)
markdown_literals :: proc(t: ^testing.T) {
    arena: virtual.Arena
    defer virtual.arena_destroy(&arena)
    context.allocator = virtual.arena_allocator(&arena)
    for pair in ([][2]string{
        {"", ""},
        {"[unfinished](foo", "<p>[unfinished](foo</p>\n"},
        {"one < two & three >", "<p>one &lt; two &amp; three &gt;</p>\n"},
        {"**unclosed and `unfinished", "<p>**unclosed and `unfinished</p>\n"},
        {"```\n[^a]: code\n**literal**", "<pre><code>[^a]: code\n**literal**\n</code></pre>\n"},
        {"<!-- **literal** -->\n\n*next*", "<!-- **literal** -->\n<p><em>next</em></p>\n"},
        {"<details>\n  <summary>*literal*</summary>\n</details>",
         "<details>\n  <summary>*literal*</summary>\n</details>\n"},
    }) { testing.expect_value(t, markdown(pair[0]), pair[1]) }
}
