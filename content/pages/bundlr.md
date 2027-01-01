---
layout: default
---

# Bundlr

When I was looking into ways of distributing a data analysis tool, I spoke to
several people who needed to run it on their own computers. I wanted to keep the
amount of software they’d have to install to a minimum.

With [Lighten](/lighten.html), I can send a colleague a single HTML file. What
if I’ve already written the application in Python and my colleague doesn’t have
Python installed?

I built Bundlr so I could package the application along with the Python
interpreter and the libraries it needs. My colleague can then unpack the archive
and run the application.

For this example I’ve packaged Black, a Python code formatter, using
[a preview of Bundlr 3.0.3](https://github.com/39fold/bundlr/tree/7f2313bf487a587d2fd870a14588a45853df3c94).
If you run `bundlr` without any arguments, it opens a form in your browser.

I entered `black==26.10.1` and left **Application entry point** blank to see
whether Bundlr could work out which command to run. It found more than one.
Black comes with both the formatter, `black`, and a server called `blackd`. I
only wanted the formatter.

<figure class="themed-screenshot">
  <img src="/images/bundlr-form.png" alt="Bundlr set to package black==26.10.1 as a console application named Black with Python 3.12. Only Linux x64 is selected.">
  <img src="/images/bundlr-form-dark.png" alt="Bundlr set to package black==26.10.1 as a console application named Black with Python 3.12. Only Linux x64 is selected.">
  <figcaption>I called the launcher <code>Black</code> and typed <code>black</code> under <strong>Application entry point</strong>. I chose <strong>Console</strong> so I could run it from a terminal.</figcaption>
</figure>

Under **Target platforms**, I left **Linux x64** ticked and chose **Package
app**. As I watched the output scroll past, I noticed two different versions of
Python.

<details>
  <summary>Package Black from the command line</summary>
  <pre><code>bundlr --name Black \
  --command black \
  --kind console \
  --target linux-x86_64 \
  black==26.10.1</code></pre>
</details>

<figure class="themed-screenshot">
  <img src="/images/bundlr-output.png" alt="Bundlr has created dist/Black-linux-x86_64.tar.gz. The log mentions Python 3.12.13, then says “Using CPython 3.15.2”.">
  <img src="/images/bundlr-output-dark.png" alt="Bundlr has created dist/Black-linux-x86_64.tar.gz. The log mentions Python 3.12.13, then says “Using CPython 3.15.2”.">
  <figcaption>I’d asked for Python 3.12. What was 3.15.2 doing there?</figcaption>
</figure>

Bundlr uses a tool called uv to install the packages. On my machine uv was using
Python 3.15.2. Which copy of Python would Black use on my colleague’s computer?

I unpacked `dist/Black-linux-x86_64.tar.gz` (36.5 MB) in another directory and
asked Black itself. For this command I set `PATH` to a directory that doesn’t
exist, so the launcher couldn’t find Python by searching the usual directories.

```sh
PATH=/nonexistent \
  ./Black --version
```

```text
black, 26.10.1 (compiled: yes)
Python (CPython) 3.12.13
```

I then tried formatting a line of Python with the same restriction.

<figure>
  <img src="/images/bundlr-run.png" alt="With PATH set to /nonexistent, the Black launcher reformats print( 1+2 ) as print(1 + 2).">
  <figcaption>I gave Black <code>print( 1+2 )</code> and got back <code>print(1 + 2)</code>.</figcaption>
</figure>

<details>
  <summary>Try the same command in the extracted folder</summary>
  <pre><code>PATH=/nonexistent \
  ./Black -c 'print( 1+2 )'</code></pre>
</details>

If you open the Linux launcher in a text editor, you can see how it finds
Python. It looks for `runtime/bin/python3` relative to the launcher’s own
location. That’s why I could move the whole folder and still run Black. I’ve
also included a list of dependencies, their licences and file checksums in the
archive.

For a colleague using Windows, I’d select **Windows x64** in Bundlr and test the
resulting archive on Windows. I’ve written a separate post on
[packaging Python applications for different operating systems](/posts/py-cross-compile.html#cross-packaging-python-with-bundlr).

[Bundlr on GitHub](https://github.com/39fold/bundlr) · [← Selected work](/#work)
