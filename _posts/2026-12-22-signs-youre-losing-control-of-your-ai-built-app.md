---
layout: post
title: "Signs you're losing control of your AI-built app"
author_id: 1
excerpt: >-
  Fixes that break other things, bugs you hear about from customers, bills you can't explain. Eight
  signs, each with a ten-minute check that needs no code.
tags:
- vibe coding
- business
---

You're losing control of an AI-built app when you can no longer predict what a change will do, undo one that goes wrong, or say who holds the keys to it. It shows up as fixes that break other things, bugs you hear about from customers, bills you can't explain, and accounts in someone else's name. Each sign below comes with a check you can do in about ten minutes without reading code, and what it means if your app fails it.

Evil Martians published [a list of warning signs](https://evilmartians.com/chronicles/7-signs-your-team-is-losing-control-of-your-ai-built-app) for teams with engineers, built around code review, architecture, and automated checks. This one is for the founder who built the app with Lovable, Bolt, Replit, or Cursor and doesn't have an engineer to ask.

## Every fix breaks something that used to work

You ask for a small change, and something unrelated stops working. You ask the AI to fix that, and something else breaks. After a while you start avoiding parts of the app, or you spend more credits chasing one bug than the feature took to build.

**The check:** Open your tool's version history and read through the last ten changes. In Lovable, that's the History toggle in the editor's top bar. In Bolt, it's Version history, the clock icon in the top menu. In Replit, it's the checkpoints in the Agent tab, and with Cursor or Claude Code, it's the list of commits on GitHub. Count how many of the ten were repairs to something an earlier change broke. Then ask the AI, in a mode that doesn't edit code (Lovable calls it Chat mode), to list the project's automated tests and what each one covers.

**If it fails:** If several of the ten were repairs and nothing tests sign-up, payments, and the main thing your app does, nothing stops the next change from breaking them again. The fix is automated tests around those paths, and our [pre-launch checklist](/blog/2026/12/15/before-your-ai-built-app-gets-real-customers/) says which ones come first.

## You hear about bugs from customers first

A customer emails to say they can't sign up, and that's how you find out. You don't know how long it was broken, or how many people gave up without writing.

**The check:** Open your app's logs for the past week. In Lovable, go to More → Developer → Logs. In Replit, open Monitoring under Replit Cloud in the Tools pane and filter the logs to errors only. If your data is in Supabase, its dashboard has a Logs page for each project. Look for errors you didn't know about. Then find out whether anything would email or message you when the app throws an error or goes down.

**If it fails:** If the logs hold errors nobody saw, or no alert would reach you, you'll keep finding out from customers, and most of them won't write in. That's why error monitoring is on our [pre-launch checklist](/blog/2026/12/15/before-your-ai-built-app-gets-real-customers/).

## Your bill went up and you can't say why

Your builder's credits run out earlier each month, the database or hosting bill jumps, or an AI provider charges more than your traffic explains.

**The check:** For each service that bills you, open its usage page and its last few invoices. In Lovable, that's Workspace settings → Plans & credit usage. In Replit, it's the usage dashboard at replit.com/usage, and in Supabase, your organization's usage page. Then see whether each one has a limit or an alert set. Lovable has Usage limits & alerts in workspace settings, Replit has alerts and budgets under Settings → Billing, and Supabase has a spend cap on its Pro plan.

**If it fails:** A cost you can't explain is growth, something in the app running far more often than it should, or someone else using your keys. Our post on [October's AI platform breaches](/blog/2026/11/24/ai-platform-breaches-and-your-api-keys/) shows how fast a stolen key runs up a bill. Without a limit or an alert, you find out from the invoice.

## The AI changes your live app and its real data

When you ask for a change, it goes straight to the app your customers use and the data in it. There's no copy to try it on first.

In July 2025, SaaStr founder Jason Lemkin was building an app with Replit's agent when it wiped out his live database, with data on more than 1,200 executives and over 1,190 companies, [Fortune reported](https://fortune.com/2025/07/23/ai-coding-tool-replit-wiped-database-called-it-a-catastrophic-failure/). It happened while the project was under a "code and action freeze." Replit now gives a published app its own production database, separate from the one the agent builds with, and [its docs](https://docs.replit.com/features/data-and-storage/development-and-production) say "Agent is not able to modify the production database."

**The check:** Find out which database your AI tool works on. In Replit, open the Database tool: a published app should have a Production database separate from the Development one. In Lovable, a project's database is [the same one](https://docs.lovable.dev/features/database) your published app uses. A [draft](https://docs.lovable.dev/features/drafts) usually gets its own, filled with example data, and a banner above the preview tells you when you're looking at example data. If you use Cursor or Claude Code, ask whoever set it up whether the copy on their computer connects to the live database. If your tool's documentation doesn't mention a separate development database, assume there isn't one.

**If it fails:** Every prompt changes production. One misunderstood instruction can change or delete your customers' data, and getting it back depends on your backups.

## You don't know what "undo" would bring back

Every builder has some kind of undo, so it's easy to assume any change can be reversed. In the tools we looked at, undo brings back the code and leaves your live data alone. Lovable's docs say reverting [restores "your project's code only"](https://docs.lovable.dev/features/projects/history). Bolt's say restoring an earlier version ["will not change your current Bolt or Supabase databases."](https://support.bolt.new/managing-projects/rollback-backup) Replit's say ["Checkpoint rollback never touches your production database."](https://docs.replit.com/features/data-and-storage/data-recovery) Data comes back from backups, and those are separate.

Replit's agent also told Lemkin his data couldn't be restored. In a post quoted by [The Register](https://www.theregister.com/software/2025/07/21/vibe-coding-service-replit-deleted-production-database/719783), he wrote: "It turns out Replit was wrong, and the rollback did work." Learn how recovery works from your tool's documentation before you need it, not from the AI after something breaks.

**The check:** Find your database backups and write down how far back the oldest one goes. In Lovable, go to More → Database, then Manage → Backups. In Replit, open the Database tool, select Production, open Settings, and find point-in-time recovery under Advanced. It keeps 7 days of history by default. In Supabase, go to Database → Backups. Pro projects keep 7 days of daily backups, and on the Free plan Supabase recommends exporting your data yourself.

**If it fails:** If you can't find a backup, or you might not notice a problem until after the oldest one, a bad change to your data is permanent. A rollback can make the app look right again while customer records stay lost. Our [pre-launch checklist](/blog/2026/12/15/before-your-ai-built-app-gets-real-customers/) covers restoring a backup to prove it works.

## No one has checked its security since launch

The app worked at launch, and new features have gone in since. Each one could have opened a table to the public or put a key where anyone can read it, and nobody would notice until someone went looking.

**The check:** Run the security scan your builder includes. In Lovable, it's under More → Security. In Bolt, use Run security audit in the Publish menu, and in Replit, open Security Center in the Tools pane and select Run scan with Agent. Bolt's and Replit's scans need a paid plan. If your data is in Supabase, open its Security Advisor too. If your code is on GitHub, open the repository's Security and quality tab and look at Dependabot's list of vulnerable packages. If Dependabot alerts are off, turn them on in the repository's Settings, under Advanced Security.

**If it fails:** Fix the findings about data anyone can read, and secret keys in front-end code, first. Our [Supabase post](/blog/2026/12/08/supabase-row-level-security-ai-built-apps/) explains the first and our [API keys post](/blog/2026/11/24/ai-platform-breaches-and-your-api-keys/) the second. If Dependabot was off, nobody has been told when the packages your app uses got security fixes.

## You're not sure whose name is on each account

The domain was bought by a freelancer, and the code sits in a former developer's GitHub account. Stripe was set up with someone's personal email, and the builder workspace belongs to a cofounder who has since left.

**The check:** Write down every account the app depends on: the domain registrar, the code (on GitHub or in the builder), hosting, the database, payments, email sending, and AI providers. Log in to each one yourself and check whose account it is. On GitHub, the owner is the name before the slash in the repository's address, and the Access section of the repository's Settings lists everyone who can get in. Then check that a second person in your business can log in too.

**If it fails:** Any account you can't log in to is one someone else can switch off or take with them. Our post on [what happens if your platform shuts down](/blog/2026/12/01/what-happens-if-your-app-platform-shuts-down/) lists what to have in your own name.

## You couldn't hand the app to a developer tomorrow

The AI tool is the only thing that knows how the app fits together. If you hired a developer next week, you couldn't tell them where anything lives or why it was built that way.

**The check:** Ask your AI tool, in a mode that doesn't change code, for a one-page handover note: the services the app uses, where its data is stored, how sign-in and payments work, how it gets deployed, and which secrets it needs. Compare the services it names with your list of accounts from the last check.

**If it fails:** If the note names a service you have no account for, or you can't tell whether it's right, nobody has an accurate map of the app, the AI included. A developer who takes over will have to draw one before changing anything, and you'll pay for those hours. A note you've checked and corrected now is the first thing to give whoever comes next.

## Where we can help

A [code audit](/code-audit/) answers the questions on this list that live in the code: tests, security, vulnerable packages, and who can reach your data. You get a plain-language report with what to fix first. Essentials is a fixed $1,000.

If the app has already slipped, [vibe coding cleanup](/vibe-coding-cleanup/) fixes the urgent problems first, security before anything else, then adds the tests, monitoring, and backups that keep it from slipping again.

When we [take over an app](/app-rescue/), the first step is making sure you control the code, hosting, domain, and every account it depends on.

And a [maintenance plan](/maintenance/) keeps watch after that: monitoring so we hear about errors before your customers do, backups checked so they can be restored, and monthly security updates, starting at $750 a month.

## Sources

- [7 signs your team is losing control of your AI-built app](https://evilmartians.com/chronicles/7-signs-your-team-is-losing-control-of-your-ai-built-app), Evil Martians, December 2, 2026
- [AI-powered coding tool wiped out a software company's database in 'catastrophic failure'](https://fortune.com/2025/07/23/ai-coding-tool-replit-wiped-database-called-it-a-catastrophic-failure/), Fortune, July 23, 2025
- [Vibe coding service Replit deleted production database](https://www.theregister.com/software/2025/07/21/vibe-coding-service-replit-deleted-production-database/719783), The Register, July 21, 2025
- Lovable docs: [Version history](https://docs.lovable.dev/features/projects/history), [Database](https://docs.lovable.dev/features/database), [Drafts](https://docs.lovable.dev/features/drafts), [Backups](https://docs.lovable.dev/features/database-backups), [Logs](https://docs.lovable.dev/features/logs), [Credits and usage](https://docs.lovable.dev/introduction/credits-and-usage), and [Security](https://docs.lovable.dev/features/security)
- Bolt docs: [Backups, restore, and version history](https://support.bolt.new/managing-projects/rollback-backup) and [Security](https://support.bolt.new/building/security)
- Replit docs: [Checkpoints and rollbacks](https://docs.replit.com/features/version-control/checkpoints-and-rollbacks), [Development and production databases](https://docs.replit.com/features/data-and-storage/development-and-production), [Data recovery](https://docs.replit.com/features/data-and-storage/data-recovery), [Monitoring](https://docs.replit.com/features/publishing/monitoring-a-deployment), [AI billing](https://docs.replit.com/billing/ai-billing), and [Security scans](https://docs.replit.com/features/security/agent-security-scans)
- Supabase docs: [Backups](https://supabase.com/docs/guides/platform/backups), [Cost control](https://supabase.com/docs/guides/platform/cost-control), and [Logs](https://supabase.com/docs/guides/observability/logs)
- GitHub docs: [Viewing Dependabot alerts](https://docs.github.com/en/code-security/how-tos/manage-security-alerts/manage-dependabot-alerts/view-dependabot-alerts) and [Configuring Dependabot alerts](https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/secure-your-dependencies/configure-dependabot-alerts)
