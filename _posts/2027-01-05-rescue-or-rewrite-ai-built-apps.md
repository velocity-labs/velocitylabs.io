---
layout: post
title: "Rescue or rewrite? A decision test for AI-built apps"
author_id: 1
excerpt: >-
  Most AI-built apps are worth rescuing. Six checks you can run in minutes without reading code,
  and what each result says about rescue or rewrite.
tags:
- vibe coding
- business
image:
  path: /images/share/posts/2027-01-05-rescue-or-rewrite-ai-built-apps.png
  width: 1200
  height: 630
  alt: "Rescue or rewrite? A decision test for AI-built apps"
---

Most apps built with Lovable, Bolt, Replit, or Cursor are worth rescuing. Missing tests and permission checks that only run in the browser can both be fixed in the app you already have, while your customers keep using it. The signals that point to a rewrite are rarer: data stored in a shape your business no longer fits, breakage spread across the whole app, or a backend that can't leave the platform it was built on.

Pragmatic Coders wrote [a guide to the same decision](https://www.pragmaticcoders.com/blog/repair-modernize-or-rewrite-a-legacy-system-how-to-decide) for companies with an engineering team and a legacy system, measured in lead times and the cost of each feature. This one is for the founder with an AI-built app and no engineer. Each check below takes minutes and needs no code.

## What a rescue and a rewrite each cost

A rescue keeps the app you have: its code, its data, your users' accounts and logins, and every fix already in it. The work goes in order of risk, security first, in small changes the app keeps running through, so customers see improvements along the way. The risk is that each fix lands in code nobody fully understands yet, which is why tests come early.

A rewrite keeps your data and your domain and replaces the code, along with every odd case it already handles. While the new app is built, new features either wait or get built twice. The data has to be moved into the new app's shape, and if your users' accounts live on the old platform, they have to move too, or every customer signs up again, as our [platform shutdown post](/blog/2026/12/01/what-happens-if-your-app-platform-shuts-down/) explains. Much of the risk arrives at the switch-over, when the new app has to do everything the old one did, including the things nobody wrote down.

Starting over is tempting with an AI tool, because a fresh prompt gets a new app running in days. But as Pragmatic Coders puts it, AI can speed up "both a well-designed solution and one based on incomplete requirements or flawed assumptions." A new prompt with the same gaps in it builds the same app with new bugs.

## Does anything check the app when it changes?

**The check:** If your code is on GitHub, open the repository and type `.test.` into the [Go to file](https://docs.github.com/en/search-github/searching-on-github/finding-files-on-github) search bar, then `.spec.`. Vitest, for example, [looks for test files](https://vitest.dev/config/include) by names like `checkout.test.ts` and `login.spec.tsx`. Look for folders named `test`, `tests`, or `spec` too. Then ask your AI tool, in a mode that doesn't change code, which of sign-up, payments, and the main thing your app does have tests.

**What it means:** No tests on their own point to a rescue. A developer can add them to the app you have, starting with those three, as our [pre-launch checklist](/blog/2026/12/15/before-your-ai-built-app-gets-real-customers/) says. They matter for a rewrite too. Without them, nothing records what the old app does, so nothing can show the new one does the same.

## Can one customer see another customer's data?

An AI-built app can hide another customer's records in its screens, which run in the browser, while the data behind them stays open to anyone who asks for it directly. OWASP's [authorization guidance](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) says "client-side logic is often easy to bypass," and that access checks belong on the server.

**The check:** Sign in as two test users and try to open each other's records, including by changing the ID in the address bar. If your data is in Supabase, open its Security Advisor and look for tables flagged as publicly accessible. Our [Supabase post](/blog/2026/12/08/supabase-row-level-security-ai-built-apps/) walks through both.

**What it means:** If the second account can see the first one's data, fix that first, whichever way you go. On Supabase, the fix is row level security, a policy on each table that the database enforces itself, and that's rescue work. Supabase's [own example policy](https://supabase.com/docs/guides/database/postgres/row-level-security) compares the signed-in user with each row's `user_id` column, so the size of the job depends on whether your tables record who owns each row. If they do, policies go on table by table. If they don't, every table needs that column and every screen that saves data has to fill it in, which is a bigger rescue and overlaps with the next check.

## Does your data have one clear place for each thing?

**The check:** Open your database's list of tables. In Lovable, go to More → Database, which [lists each table](https://docs.lovable.dev/features/database) with an approximate row count. In Bolt, click the database icon at the top center of the screen, which [opens Tables](https://support.bolt.new/bolt-cloud/database/tables). In Replit, open the Database tool, select Production Database, and [open My Data](https://docs.replit.com/features/data-and-storage/work-with-your-data). In Supabase, it's the [Table Editor](https://supabase.com/docs/guides/database/overview). Look for two tables holding the same thing, like `customers` and `clients`, or `orders` and `orders_new`. Open the tables your customers' data is in and look for a column that says which user or account each row belongs to. Then ask the AI, without changing code, to explain each table in one line and say which ones the app still uses.

**What it means:** A developer can fix some mess in place, dropping unused tables and merging duplicates one change at a time. It's still the check in this test most likely to point to a rewrite, because every screen reads and writes the data. If the business has outgrown the shape of the data, for example when the app has one user per account and you now sell to teams, most screens change whichever way you go, and building them again around the right shape can cost less. Your data comes with you either way, so a rewrite still means moving it.

## When a fix breaks something, is it always the same part of the app?

**The check:** Open your tool's version history and read the last ten changes. Our post on [losing control of your app](/blog/2026/12/22/signs-youre-losing-control-of-your-ai-built-app/#every-fix-breaks-something-that-used-to-work) says where to find it in each tool. For each change that repaired something an earlier one broke, write down which part of the app it touched, such as sign-in or payments.

**What it means:** Pragmatic Coders' guide says that when problems "are confined to a few areas, modernizing selected modules is usually the right response," and a full rewrite is for a system where "a change in one area breaks others." If the repairs cluster in one place, rebuild that part and keep the rest. That's still a rescue. If they're spread across the app and the data check also went badly, that's the strongest case for a rewrite in this test.

## Can the code run without the platform that built it?

**The check:** Find out whether your code is in a GitHub account you own, and whether your database and users' accounts can come out with it. Our post on [getting your code out of Lovable, Bolt, or Replit](/blog/2026/12/29/getting-your-code-out-of-lovable-bolt-or-replit/) covers each piece. If you built on Base44, read its [developer tools page](https://docs.base44.com/documentation/building-your-app/developer-tools): exported code "still relies on Base44 to run," and Base44 "doesn't support self-hosting."

**What it means:** If you're staying on the platform, this check decides nothing. If you need to leave, it can. With Lovable, Bolt, and Replit, the code and the data come out. Moving them is still developer work, and anything the builder provided itself has to be replaced, but the app you have comes with you. Base44 says that to run an app fully outside it, "you'd need to replace those parts with your own backend and change the code that uses them." You rebuild the backend whatever else you decide, and the question becomes how much of the rest to keep.

## Do you know exactly what the app has to do?

**The check:** Write one page: each kind of user, what each one can do, how money moves, and what the app sends people, like emails and invoices. Compare it with the [handover note](/blog/2026/12/22/signs-youre-losing-control-of-your-ai-built-app/#you-couldnt-hand-the-app-to-a-developer-tomorrow) your AI tool can write for you. Then count how much of the page changed in the last month.

**What it means:** Pragmatic Coders says a full rewrite makes sense when a company "already knows which processes and rules the system must support and how the product should work," and that if those are still changing a lot, the system should change in stages instead. If your page is short and settled, a rewrite has something to be built to. If you're still finding out what customers want, a rescue lets you keep changing the product while it gets safer, and a rewrite would be built to a page that's out of date by the time it ships.

## How to read your results

Missing tests, permission checks in the browser, and a few messy tables point to a rescue, however bad they look, because each can be fixed in the app you have. A rewrite is worth pricing when the data no longer fits the business, the breakage is spread across the app, and you can write down what the new one has to do. If you need to leave a platform whose backend can't come with you, part of the app gets rebuilt either way. When only one or two of these hold, the usual answer is a rescue that rebuilds the worst part. Whichever you choose, data that one customer can see of another's gets fixed first, because it can't wait for a rewrite.

## Three Essentials audits at $500

For the first three booked by January 31, 2027, an Essentials [code audit](/code-audit/) is $500, half its usual $1,000. Essentials is the level for answering "is this codebase OK?" We review your code, configuration, CI, and database schema, scan for security issues and leaked secrets, and grade the app on eight areas, testing and data among them. The report writes up the critical and high findings in full, with what to fix first and effort estimates, so you can weigh a rescue against a rewrite. It typically takes less than a week. If you hire us for hourly development within 30 days of the report, the $500 comes off your first invoice. To claim one, [tell us about your app](/code-audit/#contact) and mention this post.

## Sources

All read on December 24, 2026.

- [Repair, modernize, or rewrite a legacy system: how to decide](https://www.pragmaticcoders.com/blog/repair-modernize-or-rewrite-a-legacy-system-how-to-decide), Pragmatic Coders, October 8, 2026
- [Authorization cheat sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html), OWASP
- Supabase docs: [Row level security](https://supabase.com/docs/guides/database/postgres/row-level-security) and [Database](https://supabase.com/docs/guides/database/overview)
- [Database](https://docs.lovable.dev/features/database), Lovable docs
- [Database tables](https://support.bolt.new/bolt-cloud/database/tables), Bolt help center
- [Work with your data](https://docs.replit.com/features/data-and-storage/work-with-your-data), Replit docs
- [Base44 developer tools](https://docs.base44.com/documentation/building-your-app/developer-tools), Base44 docs
- [Finding files on GitHub](https://docs.github.com/en/search-github/searching-on-github/finding-files-on-github), GitHub docs
- [include](https://vitest.dev/config/include), Vitest docs
