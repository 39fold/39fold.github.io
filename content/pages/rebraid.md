---
layout: default
---

# Rebraid

While reading about the first servicing mission to the Hubble Space Telescope, I
kept coming back to these two photographs of the same galaxy. Hubble took them
34 days apart, using the same faulty mirror.

<figure id="m100">
  <img loading="eager" src="/images/hubble-m100.png" alt="The core of M100 looks hazy on the left. On the right, individual bright clusters and dark lanes stand out along the spiral arms.">
  <figcaption>Galaxy M100 on 27 November and 31 December 1993. Astronauts replaced the camera between exposures. <a href="https://science.nasa.gov/asset/hubble/pictures-of-galaxy-m100-with-hubbles-old-and-new-optics/">NASA and the Space Telescope Science Institute</a>.</figcaption>
</figure>

I could understand why the engineers would design a camera to compensate for the
fault in Hubble’s main mirror. What I couldn’t work out was how they knew
precisely how much to compensate for. How do you measure a mirror that’s already
in orbit?

I’m building Rebraid, a research wiki that runs locally in your browser. As I
was reading up on the repair, I used it to save short extracts from the
documents I came across, along with my own notes. I’ve included
[a copy of my wiki](#explore-the-wiki) so you can follow the connections between
them.

## What was still on Earth

I found part of the answer in the handbook for the new camera. The engineers had
studied photographs of stars taken by Hubble to see how the mirror spread out
the light from a star. I was less clear about the second method they’d used.

I saved a summary of that paragraph in Rebraid’s **Library**. If you select a
few lines and choose **Use a passage**, you can start a wiki page with a link
back to those lines. I called mine [Two measurements](#two-measurements).

<figure>
  <img src="/images/rebraid-library.png" alt="Rebraid’s Library lists two sources and two wiki pages. My summary of page 50 of the WFPC2 handbook is highlighted in yellow.">
  <figcaption>From the wiki page, <strong>Read source passage</strong> takes me back to the lines I used. I’d written “the equipment used to shape the mirror”. What equipment?</figcaption>
</figure>

While I was taking notes on NASA’s investigation into the fault, Rebraid
suggested I compare my page on the equipment used to test the mirror with the
passage I’d saved from the handbook.

<figure>
  <img src="/images/rebraid-suggestion.png" alt="Rebraid shows The test rig and Two measurements side by side. Each passage has a Read original passage link. Below them are Keep lead and Keep with note.">
  <figcaption>Rebraid picked out three words that appeared in both <a href="#the-test-rig">my notes on the investigation</a> and <a href="#two-measurements">my summary of the handbook</a>. They were “error”, “mirror” and “primary”.</figcaption>
</figure>

I went back to both documents. The phrase that had puzzled me in the
[handbook](https://www.stsci.edu/files/live/sites/www/files/home/hst/documentation/_documents/wfpc2/wfpc2_ihb_cycle3.pdf#page=50)
was “fixtures used during the figuring of the primary mirror”. Figuring is the
work of polishing a mirror to the right shape.

One of those fixtures was an optical instrument. Between rounds of polishing,
the team used it to check where they still needed to remove glass. They used it
again for the
[final precision test](https://ntrs.nasa.gov/api/citations/19910003124/downloads/19910003124.pdf#page=31).
According to that test, the mirror exceeded its specifications.

[Two other tests](#two-warnings) had raised doubts, but the team had discounted
both results. Why would the camera designers be interested in measurements from
the very instrument that had failed to pick up the fault?

What I’d overlooked was a detail in
[NASA’s investigation report](https://ntrs.nasa.gov/api/citations/19910003124/downloads/19910003124.pdf#page=5).
The manufacturer had kept the instrument **“exactly as it was”**.

That meant the investigators could measure the instrument itself. They found a
lens 1.3 millimetres out of position. Knowing how far out it was, they could
calculate the shape you’d end up with if you used that instrument to guide you
as you polished the mirror. The result accounted for the blur in Hubble’s
photographs.

## A mistake made on purpose

Reading the two passages together, I could see how the camera team could check
what they’d learnt from the photographs taken in orbit. The equipment that had
guided the polishing of the mirror was still on Earth, complete with the fault
that had given the mirror its shape.

I chose **Keep with note**. The next time I came across the test rig, I wanted
to remember why it mattered to the people designing the camera.

<figure>
  <img src="/images/rebraid-kept.png" alt="In Keep with note I’ve written “The preserved test apparatus became evidence for the repair. The camera designers could compare its measurements with star images from orbit.”">
  <figcaption>Once I choose <strong>Keep lead and note</strong>, I can find both passages under <strong>Connections</strong>, along with my reason for keeping them together.</figcaption>
</figure>

The new camera was called WFPC2. Its designers gave the mirrors inside it what
the handbook calls a
[“compensating ‘error’”](https://www.stsci.edu/files/live/sites/www/files/home/hst/documentation/_documents/wfpc2/wfpc2_ihb_cycle3.pdf#page=50).
They shaped them so that light spread out by Hubble’s main mirror would come
back together at the detector.

If you look again at [the photograph on the right](#m100), the original error in
the main mirror is still there. What’s changed is that the designers have
deliberately introduced a second error to compensate for it.

## How did the lens get there?

The investigators
[recreated a way to make the mistake](https://ntrs.nasa.gov/api/citations/19910003124/downloads/19910003124.pdf#page=48).
Someone setting up the instrument could have mistaken a reflection from a cap
for one from the end of a measuring rod.

The board thought this was the most likely explanation. But the
[records needed to reconstruct the original alignment](https://ntrs.nasa.gov/api/citations/19910003124/downloads/19910003124.pdf#page=42)
were missing.

I kept separate notes on [where the lens was](#wrong-curve) and
[how it might have got there](#stray-reflection). I wanted to be able to tell,
when I came back to my notes, which part the investigators had measured and
which part they’d had to reconstruct.

## Which connections did I keep?

While I was putting this example together, Rebraid suggested I compare 54 pairs
of pages based on the words they had in common. One of the words that cropped up
was **left**.

In [my note on M100](#galaxy-before), it meant the photograph on the left. In
[my note on the 2009 servicing mission](#back-to-earth), it meant that two
instruments had left the telescope.

Both notes mentioned a camera as well. As I was interested in what had happened
in the 34 days between the photographs, I skipped the link to 2009 and kept the
one to [the spacewalk on 6 December 1993](#third-spacewalk). Nine days after the
first photograph, two astronauts set out to replace the camera that took it.

I ended up keeping 24 tentative leads. For each one, I wrote down what I’d
learnt by reading the two passages together. I found that a useful way of
deciding whether a connection was worth keeping.

## Explore the wiki

Under **Connections** in Rebraid, scroll down to **Your Wiki map**. I’ve made a
read-only copy here so you can try following a lead. Start with
[The test rig](#the-test-rig). One connection takes us back to
[how the mirror got its shape](#wrong-curve). The other takes us forward to
[how the camera team worked out the correction](#two-measurements).

<figure>
  <div class="wiki-graph">
    <img src="/images/rebraid-hubble-graph.png" alt="Rebraid’s map of 24 Hubble pages. Near the bottom right, dashed lines join The test rig to Wrong curve and Two measurements.">
    <!-- HUBBLE LINKS -->
  </div>
  <figcaption>Select a yellow dot to open its wiki page. The dashed lines are the 24 leads I kept. Larger dots have more of them. Rings and dotted lines mark five further suggestions, including one between <strong>The test rig</strong> and <a href="#two-warnings">Two warnings</a>.</figcaption>
</figure>

Each page links back to the publication I was reading. Quotation marks
distinguish the authors’ words from mine.

<details>
  <summary>One more photograph. Did the new camera sharpen this star too?</summary>
  <figure>
    <img src="/images/hubble-star.png" alt="The Faint Object Camera shows a halo around a star before COSTAR and a concentrated point of light afterwards.">
    <figcaption>The same star, photographed twice by the Faint Object Camera. <a href="https://science.nasa.gov/asset/hubble/comparative-view-of-a-star-before-and-after-the-installation-of-the-corrective-optics-space-telescope-axial-replacement-costar/">NASA, ESA and the COSTAR team</a>.</figcaption>
  </figure>
  <p>This time the camera stayed on board. I saved <a href="#star-after">the star caption</a> alongside <a href="#galaxy-after">the galaxy caption</a>. Follow the connection between them to see where the correction happened in each case.</p>
</details>

<!-- HUBBLE -->

## Inside Rebraid

I’ve based Rebraid on
[Andrej Karpathy’s LLM Wiki idea](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f).
I wrote the core in Odin and compiled it to WebAssembly. Your browser stores the
library locally in IndexedDB.

You can try the comparisons I’ve described here without a language model. If you
have one running locally, you can also ask it to suggest edits to the wiki or
answer a question with references to your sources.

[Rebraid on GitHub](https://github.com/39fold/rebraid) ·
[← Selected work](/#work)
