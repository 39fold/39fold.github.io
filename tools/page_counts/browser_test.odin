#+build linux
#+feature dynamic-literals
package main

import "core:encoding/json"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:slice"
import "core:strings"
import "core:sys/posix"
import "core:testing"
import "core:time"

TEST_REPO :: "example/counter-test"
TEST_ROOT :: "https://github.com/" + TEST_REPO + "/releases/download/page-counts-v1/"
LOCAL_SHELL :: ".tools/chrome-headless-shell-linux64/chrome-headless-shell"

executable :: proc(path: string) -> bool {
	return os.is_file(path) && posix.access(strings.clone_to_cstring(path), {.X_OK}) == .OK
}

// An explicit CHROME is authoritative, even if it is wrong.
find_browser :: proc(chrome, path: string, fallback := LOCAL_SHELL) -> string {
	if strings.contains(chrome, "/") {
		return chrome if executable(chrome) else ""
	}
	names := []string {
		"google-chrome",
		"google-chrome-stable",
		"chromium",
		"chromium-browser",
		"chrome-headless-shell",
		"chrome",
	}
	if chrome != "" {names = {chrome}}
	for dir in strings.split(path, ":") {
		if dir == "" {continue}
		for name in names {
			candidate := fmt.aprintf("%s/%s", dir, name)
			if executable(candidate) {return candidate}
		}
	}
	if chrome == "" && executable(fallback) {return fallback}
	return ""
}

@(test)
browser_discovery :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	dir, err := os.make_directory_temp("", "39fold-browser-path-*", context.allocator)
	if !testing.expect_value(t, err, nil) {return}
	defer os.remove_all(dir)
	chromium := fmt.aprintf("%s/chromium", dir)
	if !testing.expect_value(t, os.symlink("/bin/true", chromium), nil) {return}
	if !testing.expect(t, write(dir, "google-chrome", []byte{})) {return}
	testing.expect_value(t, find_browser("", dir, "/bin/false"), chromium)
	testing.expect_value(t, find_browser("chromium", dir, ""), chromium)
	testing.expect_value(t, find_browser("/bin/false", dir, ""), "/bin/false")
	testing.expect_value(t, find_browser("google-chrome", dir, chromium), "")
	testing.expect_value(t, find_browser(dir, dir, chromium), "")
	testing.expect_value(t, find_browser("", "", chromium), chromium)
	testing.expect_value(t, find_browser("", "", ""), "")
}

Browser :: struct {
	input, output: posix.FD,
	session:       string,
	sequence:      int,
	buffer:        [dynamic]byte,
	requests:      [dynamic]string,
}

// Only decode the DevTools fields used by this test.
Message :: struct {
	id:        int,
	method:    string,
	sessionId: string,
	error:     struct {
		message: string,
	},
	result:    struct {
		targetId, sessionId, errorText: string,
		nodeId:                         int,
		root:                           struct {
			nodeId: int,
		},
	},
	params:    struct {
		requestId: string,
		request:   struct {
			url:     string,
			headers: struct {
				Referer: string,
			},
		},
	},
}

// The pinned Odin JSON encoder cannot marshal values of type any.
Param :: union {
	string,
	bool,
	int,
	map[string]int,
	[]map[string]string,
}
Params :: map[string]Param

send :: proc(b: ^Browser, method: string, params: Params) -> bool {
	b.sequence += 1
	command := struct {
		id:        int,
		method:    string,
		params:    Params `json:",omitempty"`,
		sessionId: string `json:",omitempty"`,
	}{b.sequence, method, params, b.session}
	packet, err := json.marshal(command)
	if err != nil {return false}
	// Chrome separates DevTools messages with a NUL byte.
	wire := strings.concatenate({string(packet), "\x00"})
	return posix.write(b.input, raw_data(wire), len(wire)) == len(wire)
}

receive :: proc(b: ^Browser, deadline: time.Tick) -> (Message, bool) {
	for {
		if end := strings.index_byte(string(b.buffer[:]), 0); end >= 0 {
			message: Message
			err := json.unmarshal(b.buffer[:end], &message)
			n := copy(b.buffer[:], b.buffer[end + 1:])
			resize(&b.buffer, n)
			if err != nil || message.error.message != "" {
				fmt.eprintln("DevTools response error", err, message.error.message)
				return {}, false
			}
			return message, true
		}
		fd := posix.pollfd {
			fd     = b.output,
			events = {.IN},
		}
		remaining := time.tick_diff(time.tick_now(), deadline)
		if remaining <= 0 {return {}, false}
		wait_ms := i32((remaining + time.Millisecond - 1) / time.Millisecond)
		ready := posix.poll(&fd, 1, wait_ms)
		if ready < 0 && posix.errno() == .EINTR {continue}
		if ready <= 0 {return {}, false}
		buf: [8192]byte
		n := posix.read(b.output, &buf[0], len(buf))
		if n < 0 && posix.errno() == .EINTR {continue}
		if n <= 0 {
			fmt.eprintln("Chrome DevTools pipe closed before the response")
			return {}, false
		}
		append(&b.buffer, ..buf[:n])
	}
}

// Intercept every HTTP request before it can reach a live release.
call :: proc(
	b: ^Browser,
	method: string,
	params: Params = nil,
	timeout := 10 * time.Second,
	wait_for_load := false,
) -> (
	Message,
	bool,
) {
	if !send(b, method, params) {return {}, false}
	id := b.sequence
	start := time.tick_now()
	deadline := time.tick_add(start, timeout)
	response: Message
	loaded := !wait_for_load
	for time.tick_since(start) < timeout {
		m, ok := receive(b, deadline)
		if !ok {break}
		// A navigation reply can precede the first usable document. Keep
		// fulfilling intercepted requests while waiting for the load event.
		if m.id == id {
			response = m
			if m.result.errorText != "" {return m, true}
		}
		if m.method == "Page.loadEventFired" && m.sessionId == b.session {loaded = true}
		if response.id == id && loaded {return response, true}
		if m.method != "Fetch.requestPaused" {continue}
		request := m.params.request
		if !strings.has_prefix(request.url, TEST_ROOT) || request.headers.Referer != "" {
			fmt.eprintln("Unexpected browser request", request.url)
			return {}, false
		}
		append(&b.requests, strings.trim_prefix(request.url, TEST_ROOT))
		if !send(
			b,
			"Fetch.fulfillRequest",
			{
				"requestId" = m.params.requestId,
				"responseCode" = 200,
				"responseHeaders" = []map[string]string {
					{"name" = "Content-Type", "value" = "image/gif"},
				},
				"body" = GIF,
			},
		) {return {}, false}
	}
	fmt.eprintln("Chrome did not complete", method, "after", time.tick_since(start))
	return {}, false
}

open_tab :: proc(b: ^Browser) -> bool {
	b.session = ""
	tab, ok := call(b, "Target.createTarget", {"url" = "about:blank"})
	if !ok {return false}
	attached, joined := call(
		b,
		"Target.attachToTarget",
		{"targetId" = tab.result.targetId, "flatten" = true},
	)
	if !joined {return false}
	b.session = attached.result.sessionId
	if _, enabled := call(b, "Page.enable"); !enabled {return false}
	if _, disabled := call(b, "Network.setCacheDisabled", {"cacheDisabled" = true});
	   !disabled {return false}
	patterns := []map[string]string{{"urlPattern" = "https://*"}, {"urlPattern" = "http://*"}}
	_, intercepted := call(b, "Fetch.enable", {"patterns" = patterns})
	return intercepted
}

visit :: proc(b: ^Browser, file, fragment: string, expected: []string, fresh := false) -> bool {
	if fresh && !open_tab(b) {return false}
	hash, _ := strings.replace_all(fragment, ":", "%3A")
	url := fmt.aprintf("file://%s#%s", file, hash)
	// Fragment changes in the same document do not fire another load event.
	nav, ok := call(b, "Page.navigate", {"url" = url}, wait_for_load = fresh)
	if !ok || nav.result.errorText != "" {return false}
	// Wait for layout and paint, including the CSS image requests.
	clip := map[string]int {
		"x"      = 0,
		"y"      = 0,
		"width"  = 1,
		"height" = 1,
		"scale"  = 1,
	}
	if _, painted := call(b, "Page.captureScreenshot", {"clip" = clip}); !painted {return false}
	doc, found := call(b, "DOM.getDocument", {"depth" = 0})
	if !found {return false}
	selector := fmt.aprintf(`[id="%s"]:target`, fragment) if fragment != "" else "#home"
	target, matched := call(
		b,
		"DOM.querySelector",
		{"nodeId" = doc.result.root.nodeId, "selector" = selector},
	)
	if !matched || target.result.nodeId == 0 {return false}
	slice.sort(b.requests[:])
	if !slice.equal(b.requests[:], expected) {
		fmt.eprintf("%s expected %v, received %v\n", url, expected, b.requests[:])
		return false
	}
	clear(&b.requests)
	return true
}

run_browser_test :: proc(t: ^testing.T) {
	arena: virtual.Arena
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)
	override := os.get_env("CHROME", context.allocator)
	chrome := find_browser(override, os.get_env("PATH", context.allocator))
	if chrome == "" {
		if override != "" {
			testing.expect(
				t,
				false,
				fmt.aprintf(
					"CHROME=%s is missing or not executable. Set CHROME to a valid browser path or unset it for automatic discovery.",
					override,
				),
			)
		} else {
			testing.expect(
				t,
				false,
				"No executable Chrome or Chromium found on PATH or at " +
				LOCAL_SHELL +
				". Set CHROME to a native browser executable.",
			)
		}
		return
	}
	dir, err := os.make_directory_temp("/tmp", "39fold-counts-*", context.allocator)
	if !testing.expect_value(t, err, nil) {return}
	defer os.remove_all(dir)
	page, read_err := os.read_entire_file("_site/index.html", context.allocator)
	if !testing.expect_value(t, read_err, nil) {return}
	if !testing.expect(t, stage(dir, string(page), TEST_REPO, ""), "stage counters") {return}
	if !testing.expect(t, write(dir, "offline.html", page)) {return}
	file := fmt.aprintf("%s/index.html", dir)
	offline := fmt.aprintf("%s/offline.html", dir)
	args := [?]cstring {
		strings.clone_to_cstring(chrome),
		"--headless",
		"--remote-debugging-pipe",
		"--disable-background-networking",
		"--no-first-run",
		"--no-proxy-server",
		"--host-resolver-rules=MAP * ~NOTFOUND",
		fmt.caprintf("--user-data-dir=%s/profile", dir),
		"about:blank",
		nil,
	}
	// Chrome reads commands on descriptor 3 and writes replies on 4.
	input, output: [2]posix.FD
	if !testing.expect_value(t, posix.pipe(&input), .OK) {return}
	defer posix.close(input[1])
	if !testing.expect_value(t, posix.pipe(&output), .OK) {
		posix.close(input[0])
		return
	}
	defer posix.close(output[0])
	pid := posix.fork()
	if pid == 0 {
		posix.close(input[1])
		posix.close(output[0])
		if posix.dup2(input[0], 3) < 0 || posix.dup2(output[1], 4) < 0 {posix._exit(126)}
		if input[0] > 4 {posix.close(input[0])}
		if output[1] > 4 {posix.close(output[1])}
		posix.execv(args[0], raw_data(&args))
		posix._exit(127)
	}
	posix.close(input[0])
	posix.close(output[1])
	if !testing.expect(t, pid > 0, "start Chrome") {return}
	defer {
		posix.kill(pid, .SIGTERM)
		posix.waitpid(pid, nil, {})
	}
	b := Browser {
		input  = input[1],
		output = output[0],
	}
	// A cold browser must initialise its profile before answering the first command.
	if _, ready := call(&b, "Browser.getVersion", timeout = 30 * time.Second); !ready {
		testing.expect(
			t,
			false,
			fmt.aprintf(
				"Could not start %s with a DevTools pipe. Check the browser output or set CHROME to another native executable.",
				chrome,
			),
		)
		return
	}
	Case :: struct {
		file, fragment: string,
		fresh:          bool,
		expected:       []string,
	}
	both := []string{"note-shape-up.gif", "site.gif"}
	cases := [?]Case {
		{file, "", true, {"site.gif"}},
		{file, "note-shape-up", false, {"note-shape-up.gif"}},
		{file, "note-shape-up:introduction", false, nil},
		{file, "note-shape-up:set-an-appetite", false, nil},
		{file, "note-thats-the-power-of-ten", false, {"note-thats-the-power-of-ten.gif"}},
		{file, "about", false, nil},
		{file, "aihub", false, nil},
		{file, "lighten", false, nil},
		{file, "poke", false, nil},
		{file, "bundlr", false, nil},
		{file, "note-shape-up", true, both},
		{file, "note-shape-up:introduction", true, both},
		{offline, "note-shape-up", true, nil},
	}
	for c in cases {
		ok := visit(&b, c.file, c.fragment, c.expected, c.fresh)
		if !testing.expect(
			t,
			ok,
			fmt.aprintf("%s#%s (fresh tab: %t)", c.file, c.fragment, c.fresh),
		) {return}
	}
}

when #config(TEST_CHROME, false) {
	@(test)
	browser_counters :: proc(t: ^testing.T) {
		run_browser_test(t)
	}
}
