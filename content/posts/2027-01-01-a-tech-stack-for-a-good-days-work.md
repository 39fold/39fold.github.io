---
layout: post
title: "A tech stack for a good day’s work"
date: 2027-01-01
draft: false
tags: [odin, ai, productivity, linux, privacy, self-hosting, collaboration]
---

**TL;DR:** I’d like a set-up that gives me long stretches of time to do the work
I enjoy, makes it easy to share what I’ve learnt and lets me choose what stays
on my machine. I’d start with Odin on Pop!_OS, a local AI agent and Forgejo on a
VPS. I’d use Proton Sheets to plan my work and Forgejo to track the technical
details.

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

[Fizzy](https://www.fizzy.do/) looks ideal for project management. Once I looked
at what I could do with Forgejo and Proton Sheets, I couldn’t see much reason to
maintain a separate board. Here’s what I’d choose today.

| Purpose                      | My choice                                                        |
| ---------------------------- | ---------------------------------------------------------------- |
| Operating system             | Linux, ideally Pop!_OS                                           |
| Programming                  | Odin                                                             |
| AI assistance                | Local models where practical, with a preference for sovereign AI |
| Version control              | Git                                                              |
| Repository hosting           | Forgejo                                                          |
| Infrastructure               | A VPS from an EU provider, hosted in the EU                      |
| Containers                   | Podman                                                           |
| Productivity                 | Proton Workspace                                                 |
| Project management           | Proton Sheets                                                    |
| Technical project management | Forgejo Issues and Projects                                      |
| Notes and documentation      | Proton Docs and Markdown                                         |
| Email                        | Proton Mail                                                      |
| Scheduling                   | Proton Calendar                                                  |
| File storage                 | Proton Drive                                                     |
| Password management          | Proton Pass                                                      |
| Video calls                  | Proton Meet                                                      |
| Instant messaging            | Delta Chat, if needed                                            |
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

For the import bug, I’d open an issue in Forgejo with the two sample references
and the expected result. I can link the fix to the issue and include it on a
[Kanban board](https://forgejo.org/docs/latest/user/collaboration/project/)
alongside the other changes planned for that release. I’d keep the file
specification in Markdown alongside the code.

What I need to know when planning the week is slightly different. Which
proposals am I waiting to hear back about? What have I committed to delivering
and when? I’d start with the project manager’s
[to-do list template in Proton Sheets](https://proton.me/business/drive/templates/to-do-list).
One row might cover the entire release, with a link to the board for the detail.
That saves me updating two lists every time I fix a bug.

## Communication

One [Proton Workspace](https://proton.me/business) subscription would cover most
of the remaining work. I’d draft proposals in Docs, store them in Drive and
share them by email. I’d use Calendar to arrange calls on Meet and Pass to
manage passwords. Proton is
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

If I lost the server, my local Git repository would still contain the fix for
the import bug. The discussion and the sample file attached to the issue would
be missing.

Each day I’d follow
[Forgejo’s backup guidance](https://forgejo.org/docs/latest/admin/setup/backup/)
and stop Forgejo on the VPS just long enough to take a consistent copy of the
repositories, database, attachments, configuration and keys. I’d restart Forgejo
before downloading the completed backup to my computer over SSH.

- **Keep a copy offline.** Once a week I’d plug an external SSD into my computer
  and use [Restic](https://restic.net/) to save an encrypted snapshot of the
  latest Forgejo backup and my essential files. I’d check that Restic had saved
  the snapshot, then eject and unplug the SSD.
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
  Forgejo on an isolated machine and check that I could find the issue, download
  its attachment and follow the link to the fix.

That’s the set-up I’d start with. If I can pick up a project after a fortnight
away without first reading a fortnight’s worth of messages, it’s doing its job.
