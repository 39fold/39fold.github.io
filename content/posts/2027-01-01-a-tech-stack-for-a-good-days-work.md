---
layout: post
title: "🧰 A tech stack for a good day’s work"
date: 2027-01-01
draft: false
tags:
  [
    odin,
    ai,
    productivity,
    markdown,
    linux,
    privacy,
    self-hosting,
    collaboration,
  ]
---

**TL;DR:** I’d like a set-up that gives me long stretches of time to do the work
I enjoy, makes it easy to share what I’ve learnt and lets me choose what stays
on my machine. I’d start with Odin on Pop!_OS, a local AI agent and Forgejo on a
VPS. I’d plan my week and write my proposals in Markdown, with the technical
details in Forgejo.

<!--more-->

If I were putting together my ideal set-up from scratch today, which tools would
I choose?

When I come back to a project after a fortnight, I’d like to find what we agreed
to do, why we agreed to it and what’s still outstanding, all in one place. In
the meantime, I’d like to be able to concentrate on another project without
being notified of every change to the first one.

Wherever possible, I’d like to keep related work under one roof. If a tool I
already use does the job well, I’m quite happy to forgo a few features and save
myself another subscription.

[Fizzy](https://www.fizzy.do/) looks ideal for keeping track of projects. What
would I put on a board of my own, though, once the technical work was in
Forgejo? Most of what I’d want to see on a Monday morning would fit on one
screen in the text editor I’d already have open.

Here’s what I’d choose today.

| Purpose                      | My choice                                                        |
| ---------------------------- | ---------------------------------------------------------------- |
| Operating system             | Linux, ideally Pop!_OS                                           |
| Programming                  | Odin                                                             |
| AI assistance                | Local models where practical, with a preference for sovereign AI |
| Version control              | Git                                                              |
| Repository hosting           | Forgejo                                                          |
| Infrastructure               | A VPS from an EU provider, hosted in the EU                      |
| Containers                   | Podman                                                           |
| Project management           | A Markdown file called `projects.md`[^1]                         |
| Technical project management | Forgejo Issues and Projects                                      |
| Proposals and documentation  | Markdown, with Pandoc for PDFs                                   |
| Notes and decisions          | Markdown                                                         |
| Email                        | Proton Mail                                                      |
| Scheduling                   | Proton Calendar                                                  |
| File sharing                 | Proton Drive                                                     |
| Password management          | Proton Pass                                                      |
| Video calls                  | Proton Meet                                                      |
| Instant messaging            | Delta Chat, if needed[^2]                                        |
| Social media                 | Minimal, if any                                                  |

## Odin on Linux

Much the same reasoning led me to
[choose Odin](/posts/two-hammers-converging-deno-typescript-elixir.html) as my
general-purpose programming language. I’d like the time I spend getting to know
a language, its standard library and its tools to be useful across as much of my
work as possible.

For example, the same Odin toolchain builds this site, checks its internal links
and runs the tests. If I need a small command-line utility, I can start with the
same compiler and its comprehensive stdlib. I also enjoy working in Odin, which
matters to me given how much time I spend programming.

My preference is Linux, [Pop!_OS](https://system76.com/support/pop-basics)
ideally. I’d use its window tiling to keep the editor and terminal side by side,
keep email and chat on a separate workspace and switch off routine desktop
notifications.

## Where I’d use an AI agent

Suppose a CSV importer treats customer references `0042` and `42` as the same
number. Once I’ve confirmed that the leading zeroes are significant, I’d write a
test with those two references. I’d also ask an agent to find everywhere else in
the code that converts a reference to a number. Fixing the importer is of
limited use if the search box still drops the zeroes.

That’s a task I’d use to compare a local model with a hosted one. I can check
the files and line numbers the agent gives me and see what it missed. I’d
include the time I spent doing that in the comparison.

In
[my earlier notes on AI tools](/posts/finding-balance-my-current-ai-development-toolstack.html)
I considered the cost of running a model locally. This is one case where I’d be
willing to pay it. The two customer references are made up, but the code I’m
asking the agent to search may well be confidential.

Generally, I prefer sovereign AI. Wherever practical, I’d run the model locally
and decide which parts of the codebase the agent can access. If I needed a
hosted model, I’d favour a European provider. I’d want to know where my data is
processed, who has access to it and whether I could switch providers without
having to change the way I work.

## Keeping track of the work

I’d use Git for version control and [Forgejo](https://forgejo.org/) on a VPS to
host my repositories as a GitHub replacement.

I think [Basecamp](https://basecamp.com/) is an excellent choice for project
management and team communication. I particularly admire the way it keeps each
discussion alongside the work it concerns.[^1]

I’d borrow that idea in Forgejo. I’d open an issue for the import bug with the
two sample references and the expected result, and use the comments to discuss
why the leading zeroes matter. I’d link the fix to the issue and track it on a
[Kanban board](https://forgejo.org/docs/latest/user/collaboration/project/)
alongside the other changes planned for that release. I’d keep the file
specification in Markdown alongside the code. Once we’d agreed how to handle the
references, I’d add a sentence to it.

> Customer references are text, so `0042` and `42` are distinct references.

What I need to know when planning the week is slightly different. Which
proposals am I waiting to hear back about? What have I committed to delivering
and when?

I’d keep a private file called `projects.md` on my computer, with a heading for
each project. Here’s what I might leave myself on a Friday afternoon.

```markdown
## CSV importer

- [x] Agree how to handle leading zeroes.
- [ ] Send the client a test build by 22 January.

The importer now keeps 0042 and 42 separate. Next time, check that an exact
search for 42 only finds one record.

[Import bug](https://forgejo.example.org/client/importer/issues/27)
```

It’s the line beginning “Next time” I’d be most pleased to find after a
fortnight away. I can get the list of outstanding bugs from Forgejo. What I’m
liable to forget is where I’d got to when I closed the editor.

## Communication

I’d draft a proposal in `proposal.md` and use
[Pandoc](https://pandoc.org/MANUAL.html#creating-a-pdf) to make a PDF to send to
the client. If we wanted to edit the wording together, I’d use Proton Docs. I’d
turn to Proton Sheets if we wanted to see how changing the number of days on
each part of the project affected the overall cost.[^3]

One [Proton Workspace](https://proton.me/business) subscription would cover
both. I’d use Mail for correspondence, Drive to share files, Calendar to arrange
calls on Meet and Pass to manage passwords. Proton is
[based in Switzerland](https://proton.me/about/team), outside the EU.

I’d be quite happy to read through a dozen updates to an issue in one go. I’d be
less keen on a dozen interruptions. In
[Gloria Mark and her co-authors’ study](https://www.ics.uci.edu/~gmark/chi08-mark.pdf),
participants reported more stress and frustration when interrupted, even though
they worked through their emails at a faster pace.

For DMs I’d consider using [Delta Chat](https://delta.chat/en/).

## Hosting

I’d run Forgejo on a virtual private server from an EU company and choose a data
centre in the EU
([EU Alternative’s guide for bootstrappers](https://eualternative.eu/guides/bootstrapper-free-tier-eu-stack/)).
I’d use Podman for containers.

## Backups and recovery

If I lost the server, I could still open `projects.md`. The link to the issue
would be dead. My local Git repository would contain the fix and the sentence
about leading zeroes, but I’d lose the discussion and the sample file attached
to the issue.

Each day I’d follow
[Forgejo’s backup guidance](https://forgejo.org/docs/latest/admin/setup/backup/)
and stop Forgejo on the VPS just long enough to take a consistent copy of the
repositories, database, attachments, configuration and keys. I’d restart Forgejo
before downloading the completed backup to my computer over SSH.

- **Keep a copy offline.** Once a week I’d plug an external SSD into my computer
  and use [Restic](https://restic.net/) to save an encrypted snapshot of the
  latest Forgejo backup and my essential files, including `projects.md` and my
  proposals. I’d check that Restic had saved the snapshot, then eject and unplug
  the SSD.
- **Automate the daily backup and report failures.** I’d schedule the daily job
  with a systemd timer on my computer. After downloading the backup, the job
  would use the [Proton Drive CLI](https://proton.me/support/drive-cli) to
  upload a dated copy along with my essential files. I’d have it email me if any
  step failed. A separate check at login would warn me if the last successful
  upload was over 24 hours ago or the last SSD snapshot over a week old. That
  also catches a job that never ran.
- **Keep recovery keys offline.** I’d keep a printed copy of the Restic
  password, my
  [Proton recovery phrase](https://proton.me/support/recovery-phrase) and
  two-factor recovery codes in a secure place away from the computer and the
  SSD.
- **Test both copies.** Once a month I’d
  [restore a project from the SSD](https://restic.readthedocs.io/en/stable/050_restore.html)
  and download the same project from Proton Drive into a separate folder. I’d
  open the files and run the tests on each copy. Once a quarter I’d restore
  Forgejo on an isolated machine and use the issue number in `projects.md` to
  find the discussion, download the attachment and follow the link to the fix.

And on that first Monday back, I’d open `projects.md`, import the two records
and type `42` into the search box.

[^1]:
    Much as I like [Basecamp](https://basecamp.com/), I’d like to keep the
    number of tools I use to a minimum. Having to
    [link the plan to the discussion](#keeping-track-of-the-work) myself seems a
    small price to pay.

[^2]:
    If a chat interface was required, I’d probably keep chats separate from my
    Proton Mail inbox. [Delta Chat](https://delta.chat/en/help) automatically
    sets up [Chatmail relays](https://chatmail.at/), which use email protocols
    to deliver end-to-end encrypted messages.

[^3]:
    A programme manager at Proton describes
    [how they track projects in a spreadsheet](https://proton.me/business/blog/project-tracking).
    If you’d like to try it,
    [Proton’s free to-do list templates](https://proton.me/business/drive/templates/to-do-list)
    include a
    [weekly list](https://drive.proton.me/urls/8VAZ797AK0#6OpiijXUae42) and a
    [project manager’s template](https://drive.proton.me/urls/5X741ADXE4#bD0Sy3yEs3aO).
