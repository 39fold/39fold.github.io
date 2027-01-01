---
layout: default
---

# Lighten

I was inspired to build Lighten by a conversation with a colleague whose work
also involves reading through records and manually entering the details into a
database. They wanted an AI helper that could read text from screenshots and act
as a second pair of eyes before they saved each entry.

This process is inherently error-prone. I kept thinking about what happens when
a value is copied incorrectly, or when two records from the same source
disagree. If you’ve already found a weight on an admission form, what would
prompt you to keep looking?

Lighten uses optical character recognition (OCR) to turn a screenshot into
searchable text. For longer documents, you can choose **Share a window**, check
the area you’d like Lighten to read and choose **Read as I scroll**. It keeps
the original images alongside the text so you can check what it read.

Once you’ve downloaded the HTML file, you don’t need an internet connection.
Your browser handles screen capture, OCR and search. For these steps, the images
and text stay on your machine.

I’ve put together twelve fictional records covering three years of Patient A’s
care. Our job is to find the weight on admission and the date of an operation.

If you’d like to follow along,
[download Lighten.html](https://github.com/39fold/lighten/releases/download/v1.2.0/Lighten.html)
(v1.2.0, 9.73 MB) and open it in a desktop browser. Lighten hasn’t been
clinically validated, so please use fictional material only.

<figure class="themed-screenshot">
  <img src="/images/lighten-demo.png" alt="Lighten’s Collect screen. The fictional case for Patient A sits beside the options to choose a screenshot or share a window.">
  <img src="/images/lighten-demo-dark.png" alt="Lighten’s Collect screen. The fictional case for Patient A sits beside the options to choose a screenshot or share a window.">
  <figcaption>Under <strong>Collect</strong>, choose <strong>Try a fictional case</strong>. I’ve deliberately put the records out of chronological order.</figcaption>
</figure>

## Two digits out of place

Let’s start with the weight. Once Lighten has read all twelve records, it opens
the **Case guide** in **Explore**. Choose **Find “weight”** and you’ll see two
matches under **Your sources**, both dated 16 September 2024.

<figure class="themed-screenshot">
  <img src="/images/lighten-results.png" alt="Lighten highlights “weight” in two search results. Surgical admission gives 46.2 kg. Admission correction mentions both 42.6 kg and 46.2 kg.">
  <img src="/images/lighten-results-dark.png" alt="Lighten highlights “weight” in two search results. Surgical admission gives 46.2 kg. Admission correction mentions both 42.6 kg and 46.2 kg.">
  <figcaption>Both records mention 46.2 kg. Only one mentions 42.6 kg. Which weight would you enter?</figcaption>
</figure>

The first result gives us the weight recorded on admission. Had I stopped
reading at 46.2 kg, I’d have missed the last line of the very same record.

> Parent queries the weight on the admission form.

That’s what would prompt me to keep looking. If we open the second result,
**Admission correction**, we can compare the text Lighten read with the
original. **Enlarge original** lets us take a closer look at the figures.

<figure class="themed-screenshot">
  <img src="/images/lighten-correction.png" alt="Lighten shows the original admission correction on the left and the extracted text on the right, with the word weight highlighted.">
  <img src="/images/lighten-correction-dark.png" alt="Lighten shows the original admission correction on the left and the extracted text on the right, with the word weight highlighted.">
  <figcaption>The correction at 18:30 reads “Repeat weight 42.6 kg. Please replace 46.2 kg.”</figcaption>
</figure>

The 6 and the 2 had been transposed on the admission form. The second mention of
46.2 kg tells us which value to replace. I’d enter **42.6 kg** in the database.

## When did the procedure take place?

The booking letter gives us a date for the procedure. How do we know whether it
went ahead?

The **Case guide** folds away when we search. Open it again and choose **Find
“closure”**. This time we get six matches. I’ve taken one line from each of
three records and put them in chronological order.

**Booking letter**

> Device closure booked for 15 April 2024.

**Cath lab note**

> Device closure was cancelled on 15 April 2024.

**Operation note**

> Surgical patch closure completed on 17 September 2024.

I’d enter **17 September 2024**. There’s another record that helps us check this
date, but our search didn’t pick it up.

<details>
  <summary>Which record did we miss?</summary>
  <p>If you clear the search and open <strong>Ward round</strong>, you’ll find this entry for 19 September.</p>
  <figure class="themed-screenshot">
    <img src="/images/lighten-ward.png" alt="Patient A’s fictional ward round record dated 19 September 2024. The first line reads “Day two after the patch repair.”">
    <img src="/images/lighten-ward-dark.png" alt="Patient A’s fictional ward round record dated 19 September 2024. The first line reads “Day two after the patch repair.”">
    <figcaption>“Day two after the patch repair” takes us back to <strong>17 September</strong>.</figcaption>
  </figure>
  <p>The ward team referred to the procedure as a “patch repair”. The word “closure” doesn’t appear anywhere in the entry.</p>
</details>

I’ve included an answer key in the **Case guide**. Open **Check your timeline
against the fictional records** and you can go straight from each entry to the
original images to check both answers for yourself.

## Try the same search offline

If you disconnect from the internet and reopen the HTML file, you can repeat the
whole exercise. The file contains the records, the OCR software and the search
code I wrote in Odin and compiled to WebAssembly.

We’ve managed to find both answers without using a language model. Coming back
to my colleague’s request for a second pair of eyes, I was interested in whether
a model could piece together a timeline from all twelve records. Would it come
to the same conclusions as we did?

In the **Case guide**, choose **Prepare a question about all 12 records**. This
opens **Ask** without sending anything. If you’ve still got “closure” in the
search box, Lighten tells you that six of the twelve selected records are hidden
by the search. Open **Review selection** and you’ll see why that matters. If
we’d sent just the matches, we’d have left out both records we used to check the
weight.

If you have a text model running locally in Ollama, you can choose **Connect to
Ollama**, pick a model and send the question and selected text for a draft
timeline. The images stay in your browser.

I’d check the timeline against the same records we’ve just read. Which weight
did the model pick up? Did it distinguish between the procedure booked for April
and the one that went ahead in September?

[Lighten on GitHub](https://github.com/39fold/lighten) ·
[← Selected work](/#work)
