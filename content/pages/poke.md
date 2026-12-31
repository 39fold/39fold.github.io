---
layout: default
---

# Poke

One thing I missed when moving from Azure DevOps Boards to GitHub Issues
was being able to break a ticket down into smaller tasks without
cluttering the issue tracker.

I built Poke to give myself a personal to-do list for each GitHub issue
or sub-issue assigned to me. I can also leave myself a note against the
issue, which comes in handy when I’m trying to remember where I got to
the previous day.

## How far do you break down a ticket?

GitHub’s sub-issues are useful for dividing work among colleagues. Everyone
can see who’s responsible for what and how the work is progressing.

Once I’ve taken on a sub-issue, I might have another dozen things to
check. If I left a comment every time I tried something, anyone looking
for a decision we’d made would have to wade through my working notes
to find it.

Suppose a colleague asks me for a detailed breakdown of a model’s
results. The model has already run, but whoever ran it didn’t ask it to
save that level of detail.

I could run it again. What if someone else has already done so?

Let’s say I’ve been assigned a ticket to check whether the results
pipeline reuses an earlier run when it can. Which of my findings would
you expect to see on the ticket?

## Where did the second run go?

I use `poke sync` to fetch the issues assigned to me. From then on I can
work on my list offline. I’ve used a fictional issue for this example
and stored its GitHub URL in `$issue`.

The first thing I’d like to know is where the pipeline looks for the
detailed results.

```sh
poke task add "$issue" \
  "Find where the pipeline looks for full results"
```

In our example, nobody’s asked for the full results yet. The pipeline
runs a copy of the scenario, saves the full results and records the new
run ID alongside the original.

I’d be interested to see what happens if I ask for the same breakdown
tomorrow. I’d expect to get the results from the second run. There
shouldn’t be a third.

Here’s what `poke show "$issue"` gives me halfway through the exercise.

<figure>
  <img src="/images/poke-checklist.png" alt="Poke checklist for demo/pipeline#42. Three tasks are complete. I found where the pipeline looks for full results, tried a scenario without them and checked the new run ID on the original. I still need to request the same breakdown again, check what happens if the copy is missing and document both cases.">
  <figcaption>I’ve checked that the original run points to the copy. I still need to check that the pipeline uses it.</figcaption>
</figure>

If I’m working on several tickets, `poke next` shows me the first
unfinished task on each. For this one, I’m up to the second request.

## What if the ID is there but the results are gone?

Before I repeat the request, I’d like to make a note of something
else to try.

```sh
poke note set "$issue" \
  "Try a valid run ID with the results file missing."
```

Should the pipeline automatically run another copy or stop and tell
us what’s missing? I’d prefer it to stop. I’d like to know what
happened to the results before we run the model again.

The reminder is for my benefit. What we agree the pipeline should do
is a decision I’d want my colleagues to be able to find on GitHub.

## From working notes to a progress update

Poke only reads from GitHub. It keeps my tasks and notes in a local
SQLite database, so I can tick off a task without posting anything to
the issue.

<figure>
  <img src="/images/poke-repeat.png" alt="After poke task done 4, poke next switches from repeating the request to checking for a missing copy. The saved note says to try a valid run ID with the results file missing.">
  <figcaption>After I tick off the second request, <code>poke next</code> brings up task five. With <code>poke note show "$issue"</code> I can see exactly how I planned to test it.</figcaption>
</figure>

One thing I’d like to explore in a future release is whether a local
language model could use my checklist and notes to draft a progress
update. Suppose I’ve just confirmed that the pipeline reused the second
run. Here’s the sort of update I’d find useful.

> I requested the same breakdown twice. The second request reused the
> saved results. I still need to check what happens if the run ID is
> there but the results file is missing.

I could review the draft, make any corrections and post it as a comment
on the issue or sub-issue. My working notes would stay on my computer.

[Poke on GitHub](https://github.com/39fold/poke) ·
[← Selected work](/#work)
