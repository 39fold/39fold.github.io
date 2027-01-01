---
layout: default
---

# Bundlr

When I was looking into ways of distributing a data analysis tool,
I spoke to several people who needed to run it on their own computers.
I wanted to keep the amount of software they’d have to install to a
minimum.

With [Lighten](/lighten.html), I can send a colleague a single HTML
file. What if I’ve already written the application in Python and my
colleague doesn’t have Python installed?

I built Bundlr so I could package the application along with the Python
interpreter and the libraries it needs. My colleague can then unpack the
archive and run the application.

For this example I’ve used Black, a Python code formatter. Here are the
settings for Linux x64.

<figure>
  <img src="/images/bundlr-form.png" alt="Bundlr set to package black==26.10.1 as a console application named Black with Python 3.12. Only Linux x64 is selected.">
  <figcaption>Black comes with two commands, <code>black</code> and <code>blackd</code>. I’ve selected <code>black</code> under <strong>Application entry point</strong> so that the launcher runs the formatter.</figcaption>
</figure>

<details>
  <summary>Package Black from the command line</summary>
  <pre><code>bundlr --name Black \
  --command black \
  --target linux-x86_64 \
  black==26.10.1</code></pre>
</details>

If you already have Python installed, how do you know which copy Black
is using?

I unpacked the 36.5 MB archive in another directory. For this one
command, I set `PATH` to a directory that doesn’t exist. That way the
launcher couldn’t find Python by searching the usual directories.

<figure>
  <img src="/images/bundlr-run.png" alt="With PATH set to /nonexistent, the Black launcher reformats print( 1+2 ) as print(1 + 2).">
  <figcaption>I gave Black <code>print( 1+2 )</code> and got back <code>print(1 + 2)</code>.</figcaption>
</figure>

<details>
  <summary>Try the same command in the extracted folder</summary>
  <pre><code>PATH=/nonexistent \
  ./Black -c 'print( 1+2 )'</code></pre>
</details>

If you open the `runtime` directory in the extracted folder, you’ll find
the copy of Python 3.12.13 the launcher used. I’ve also included a list
of dependencies, their licences and file checksums in the archive.

For a colleague using Windows, I’d select **Windows x64** in Bundlr
and test the resulting archive on Windows. I’ve written a separate
post on [packaging Python applications for different operating systems](/posts/py-cross-compile.html#cross-packaging-python-with-bundlr).

[Bundlr on GitHub](https://github.com/39fold/bundlr) ·
[← Selected work](/#work)
