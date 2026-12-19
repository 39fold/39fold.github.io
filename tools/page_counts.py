"""Add CSS counters to the Pages artifact only. Local Odin builds stay offline."""
import base64
from html.parser import HTMLParser
import os
from pathlib import Path
import re
import subprocess
import tempfile

TAG = "page-counts-v1"
GIF = base64.b64decode("R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7")


class Views(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        key = attrs.get("id", "")
        if key == "work" or "view" in attrs.get("class", "").split():
            if not re.fullmatch("[a-zA-Z][a-zA-Z0-9_-]*", key):
                raise ValueError("Unexpected view ID")
            if key != "home":
                self.ids.append(key)


def counted_html(html, repo, views):
    # Use one constant URL per view, even for headings and footnotes.
    root = f"https://github.com/{repo}/releases/download/{TAG}"
    rules = ['@media screen {',
             'body::after, #work:target::after, main > .view:is(:target,:has(:target))::after'
             ' { content:""; position:fixed; inset:0 auto auto 0; width:1px; height:1px; pointer-events:none }',
             f'body::after {{ background-image:url("{root}/site.gif") }}',
             '@supports selector(:has(*)) {']
    for key in views:
        target = ':target' if key == 'work' else ':is(:target,:has(:target))'
        rules.append(f'#{key}{target}::after {{ background-image:url("{root}/{key}.gif") }}')
    rules.append('} }')
    head = '<meta name="referrer" content="no-referrer">\n<style>' + '\n'.join(rules) + '</style>\n'
    notice = ('<p>This site estimates visits from GitHub image requests. '
              'GitHub receives your IP address and browser information. '
              'I see aggregate download counts.</p>')
    if html.count('<body id="top">') != 1 or html.count('<summary>Colophon</summary>') != 1:
        raise ValueError("Missing document or colophon")
    return html.replace('<body id="top">', head + '<body id="top">').replace(
        '<summary>Colophon</summary>', '<summary>Colophon</summary>' + notice)


def gh(*args):
    return subprocess.check_output(["gh", *args], text=True).strip()


def prepare(repo, keys):
    # Never overwrite an asset. GitHub would reset its download count.
    api = f"repos/{repo}/releases"
    release = gh("api", "--paginate", f"{api}?per_page=100", "--jq",
                 f'.[] | select(.tag_name == "{TAG}") | .id')
    if not release:
        gh("release", "create", TAG, "--repo", repo, "--target", os.environ["GITHUB_SHA"],
           "--prerelease", "--latest=false", "--title", "Approximate page opens",
           "--notes", "One transparent image per view. Downloading or replacing these files changes the totals.")
        release = gh("api", f"{api}/tags/{TAG}", "--jq", ".id")
    assets = gh("api", "--paginate", f"{api}/{release}/assets?per_page=100", "--jq",
                '.[] | select(.state == "uploaded") | [.name,.download_count] | @tsv')
    counts = {name: int(n) for name, n in (line.split("\t") for line in assets.splitlines())}
    with tempfile.TemporaryDirectory() as tmp:
        missing = []
        for key in keys:
            path = Path(tmp, key + ".gif")
            if path.name not in counts:
                path.write_bytes(GIF)
                missing.append(str(path))
        if missing:
            gh("release", "upload", TAG, "--repo", repo, *missing)
    return {key: counts.get(key + ".gif", 0) for key in keys}


def main():
    repo = os.environ["GITHUB_REPOSITORY"]
    path = Path("_site/index.html")
    html = path.read_text()
    views = Views()
    views.feed(html)
    if "index" not in views.ids or not any(key.startswith("note-") for key in views.ids):
        raise ValueError("Missing notes")
    counted = counted_html(html, repo, views.ids)
    counts = prepare(repo, ["site", *views.ids])
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as out:
        print("### Approximate lifetime opens\n", file=out)
        print("Site loads (including direct article links):", counts.pop("site"), file=out)
        print("\nView | Image requests\n---|---:", file=out)
        for key, count in sorted(counts.items(), key=lambda item: -item[1]):
            print(f"`{key}` | {count}", file=out)
    # Leave the original working HTML in place if setup fails.
    temporary = path.with_suffix(".tmp")
    temporary.write_text(counted)
    temporary.replace(path)


if __name__ == "__main__":
    main()
