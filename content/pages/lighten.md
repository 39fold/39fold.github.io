---
layout: default
---

# Lighten

I was inspired to build Lighten by a conversation with a colleague whose
work also involves reading through records and manually entering the
details into a database. They wanted an AI helper that could read text
from screenshots and act as a second pair of eyes before they saved each
entry.

This process is inherently error-prone. I kept thinking about what
happens when a value is copied incorrectly, or when two records
from the same source disagree. If you’ve already found a weight on an
admission form, what would prompt you to keep looking?

Lighten uses optical character recognition (OCR) to turn a screenshot
into searchable text. For longer documents, you can share a browser tab
with Lighten. It reads the text in real time as you scroll and keeps the
original images alongside it so you can check what it read.

Once you’ve downloaded the HTML file, you don’t need an internet
connection. Your browser handles screen capture, OCR and search.
For these steps, the images and text stay on your machine.

I’ve included a demo to showcase Lighten’s features. The twelve fictional
records in the demo follow Patient A over three years of care. Our job is
to find the weight on admission and the date of an operation.

If you’d like to follow along, [download Lighten.html](https://github.com/39fold/lighten/releases/download/v1.0.0/Lighten.html)
(9.72 MB) and open it in a desktop browser. Lighten hasn’t been clinically
validated, so please use fictional material only.

<figure>
  <img src="/images/lighten-demo.png" alt="Lighten’s fictional demo, Patient A · What actually happened?, with a button to read 12 fictional records.">
  <figcaption>Under <strong>Collect</strong>, choose <strong>Read 12 fictional records</strong>. I’ve deliberately put the records out of chronological order.</figcaption>
</figure>

## Two digits out of place

Let’s start with the weight. Once Lighten has read all twelve records,
we can search across them in **Explore**. Choosing **Find “weight”**
brings up two records, both dated 16 September 2024.

<figure>
  <img src="/images/lighten-results.png" alt="Lighten highlights “weight” in two search results. Surgical admission gives 46.2 kg. Admission correction mentions both 42.6 kg and 46.2 kg.">
  <figcaption>Both records mention 46.2 kg. Only one mentions 42.6 kg. Which weight would you enter?</figcaption>
</figure>

The first result gives us the weight recorded on admission. Had I
stopped reading at 46.2 kg, I’d have missed the last line of the very
same record.

> Parent queries the weight on the admission form.

That’s what would prompt me to keep looking. If we open the second
result, **Admission correction**, we can compare the text Lighten read
with the original. **Enlarge original** lets us take a closer look at
the figures.

<figure>
  <img src="/images/lighten-correction.png" alt="Lighten shows the original admission correction on the left and the extracted text on the right, with the word weight highlighted.">
  <figcaption>The correction at 18:30 reads “Repeat weight 42.6 kg. Please replace 46.2 kg.”</figcaption>
</figure>

The 6 and the 2 had been transposed on the admission form. The second
mention of 46.2 kg tells us which value to replace. I’d enter **42.6 kg**
in the database.

## When did the procedure take place?

The booking letter gives us a date for the procedure. How do we know
whether it went ahead?

Back in **Explore**, **Find “closure”** brings up six records. I’ve
taken one line from each of the following documents and put the three
entries in chronological order.

**Booking letter**

> Device closure booked for 15 April 2024.

**Cath lab note**

> Device closure was cancelled on 15 April 2024.

**Operation note**

> Surgical patch closure completed on 17 September 2024.

I’d enter **17 September 2024**. There’s another record that helps us
check this date, but our search didn’t pick it up.

<details>
  <summary>Which record did we miss?</summary>
  <p>If you clear the search and open <strong>Ward round</strong>, you’ll find this entry for 19 September.</p>
  <figure>
    <img src="/images/lighten-ward.png" alt="Patient A’s fictional ward round record dated 19 September 2024. The first line reads “Day two after the patch repair.”">
    <figcaption>“Day two after the patch repair” takes us back to <strong>17 September</strong>.</figcaption>
  </figure>
  <p>The ward team referred to the procedure as a “patch repair”. The word “closure” doesn’t appear anywhere in the entry.</p>
</details>

I’ve included an answer key in the demo. You’ll find it under **Check
your timeline against the fictional records** in **Explore**. Each
entry links back to the original records so you can check both answers
for yourself.

## Try the same search offline

If you disconnect from the internet and reopen the HTML file, you can
repeat the whole exercise. The file contains the records, the OCR
software and the search code I wrote in Odin and compiled to WebAssembly.

We’ve managed to find both answers without using a language model.
Coming back to my colleague’s request for a second pair of eyes, I was
interested in whether a model could piece together a timeline from all
twelve records. Would it come to the same conclusions as we did?

If you have a text model running locally in Ollama, choose **Prepare
a question about all 12 records**. In **Ask**, you can review the
question and the selected records before sending the text to Ollama
for a draft timeline with quotations.

I’d check the timeline against the same records we’ve just read. Which
weight did the model pick up? Did it distinguish between the procedure
booked for April and the one that went ahead in September?

[Lighten on GitHub](https://github.com/39fold/lighten) ·
[← Selected work](/#work)
