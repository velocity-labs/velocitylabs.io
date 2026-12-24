---
layout: post
title: "Getting your code out of Lovable, Bolt, or Replit"
author_id: 1
excerpt: >-
  Your code, secrets, domain, and database each leave Lovable, Bolt, or Replit a different way. Where
  each one lives, and how to check you have a copy.
tags:
- vibe coding
- business
---

Getting your code out of Lovable, Bolt, or Replit covers more than the code. Your app also runs on secrets (the keys for services like Stripe or OpenAI), a domain, and a database, and each one leaves the platform a different way. You can do most of it yourself from each platform's own settings, without a developer.

Our post on [what happens if your platform shuts down](/blog/2026/12/01/what-happens-if-your-app-platform-shuts-down/) covers why to have these in place before you need them. This one covers how, platform by platform. The menu names come from each platform's documentation as of December 21, 2026. If a menu has moved since, check the linked page.

## How do I get my code into my own GitHub account?

A GitHub repository you own beats a download, because it stays current as you keep building, and it's what a developer or a hosting service will ask for. All three platforms can sync to one, and you need your own GitHub account first.

In Lovable, a workspace owner or admin connects GitHub once: in **Workspace settings → Git → GitHub**, click **Add connection**, then **Add account**, pick your GitHub account in the popup, and click **Install & Authorize**. Then, in the project, open **More → Developer → Git → GitHub** and click **Connect** next to that account. [Lovable's GitHub guide](https://docs.lovable.dev/integrations/github) says it creates a new private repository and keeps it in sync both ways, as long as you don't delete the repository. On a paid plan, **Download codebase** in the same **More → Developer → Git** section saves a zip instead.

In Bolt, only the project's owner can connect GitHub. Click the GitHub icon in the top-right corner, then **Log in to GitHub**, **Authorize**, and **Install the GitHub App**, choose which repositories Bolt can reach, and click **Install & Authorize**. Click the GitHub icon again, name the repository, and click **Create repository**. [Bolt's GitHub page](https://support.bolt.new/integrations/git) says the repository starts private and Bolt commits and syncs each change to it automatically. For a one-off copy, click the project title in the top left and choose **Download**. You can't download from a phone.

In Replit, open **Tools**, then **Git** under **Setup**. If the project has no repository yet, click **Initialize Git Repository**. Replit's [Git pane page](https://docs.replit.com/features/workspace-tools/git-interface) and its guide to [copying a project](https://docs.replit.com/teams/identity-and-access-management/manually-copy-projects) say to connect a GitHub repository there (a private one, the guide says), then commit and push. Neither lists the clicks for connecting. GitHub gets only what you push, so push again after each round of changes. For a zip, open the three-dot menu at the top of the file tree and choose **Download as zip**. Keep that file private: the same guide notes that a project's hidden `.cache` folder holds cached secret values.

To check it worked, open the repository on GitHub while signed in as yourself. It should sit under your own account or your company's organization, marked Private, with a recent date on the latest commit. For a zip, unzip it and make sure the folders have files in them.

## Where are my app's secrets, and can I copy them?

Secrets are the keys your app uses to reach other services, like payments, email, and AI models. They don't travel with the code on any of the three platforms. What differs is whether the platform will show you the values again.

In Lovable, open **More → Secrets**. It lists each secret's name and the date it was added, but never the value. [Lovable's secrets page](https://docs.lovable.dev/features/secrets) calls them write-only. Copy the names, and get each value from the service that issued it. The public values your front end needs, like the Supabase URL and publishable key, are in the `.env` file that comes with the code.

In Bolt, click the database icon at the top, then **Secrets**. Only the project owner can open it (on a team, co-owners and admins can too). [Bolt's secrets page](https://support.bolt.new/bolt-cloud/database/secrets) says it doesn't show a value again once it's saved, so here too you copy the names and get the values from each service. The ones whose names start with `SUPABASE_` are created by Supabase, which runs Bolt's database.

In Replit, open **Tools**, then **Secrets** under **Setup**. Replit does show values: click the eye icon next to each one. [Replit's secrets page](https://docs.replit.com/core-concepts/project-editor/app-setup/secrets) adds that your published app can use different values, which you'll find under **Publishing → Adjust settings → Production app secrets**. Treat `DATABASE_URL` with care, because it contains your database's password.

When you set the app up somewhere else, create new keys at each service instead of copying the old ones across, and revoke the old ones once the new host is live. Our post on [October's AI platform breaches](/blog/2026/11/24/ai-platform-breaches-and-your-api-keys/) covers why the order matters.

To check it worked, your list should have a line for every secret name the platform shows, with the service it belongs to and the account it's in. If you can't sign in to one of those accounts, that's the gap to close first.

## How do I move a domain I bought through the builder?

If you bought your domain at a registrar like GoDaddy or Namecheap and connected it to the builder, it's already yours, and moving the app later means changing its DNS records there. If you bought it through the builder, the builder holds the registration, and getting it out takes a few steps and, for a new domain, some waiting.

In Lovable, go to **Workspace settings → Build → Domains**, open the domain, and choose **Transfer out** from the three-dot menu on the **Lovable manages registration** card. Turn off **Transfer lock**, click **Reveal authorization code**, and give that code to your new registrar. A domain can't transfer for 60 days after it's registered, and Lovable shows the date it becomes eligible. Time it carefully: [Lovable's domain page](https://docs.lovable.dev/features/custom-domain-buy) says the domain stops serving your Lovable app as soon as the transfer completes, so have its DNS records ready at the new registrar.

In Bolt, you first move the domain into your own Name.com account. Create a Name.com account, verify your contact details on its **Default Contacts** page, copy your Name.com account code, and email Bolt support from your Bolt account's address with the domain and that code. [Bolt's domain page](https://support.bolt.new/bolt-cloud/domains/purchase) says you can do this five days after buying the domain. Moving it on to another registrar has to wait 60 days, and a domain Bolt gave you free in a promotion stays for a year. After the move the domain keeps Bolt's DNS settings, so your site keeps working, but Bolt turns off its auto-renewal, so turn it on in Name.com.

In Replit, there's no button for it. [Replit's domain page](https://docs.replit.com/build/domain-purchasing) says to contact Replit Support to transfer a domain to another registrar, after the 60-day wait that ICANN rules require for new domains. Until then, selecting the domain in the **Domains** tool shows its renewal date and the **Auto renewal** toggle.

To check it worked, sign in at your registrar. The domain should be listed in your account, with you or your company as the registrant and auto-renew on. Then load your site to make sure it still answers.

## How do I get a copy of my database?

The database holds your customers' accounts and everything they've entered, and it's where the three platforms differ most.

In Lovable, go to **More → Database**, click **Manage**, then **Settings**. Under **Export project data**, click **Export data**, then **Export** on the **Database** card, then **Start export**. Lovable emails you when it's ready and saves the file to your project's storage, so download it from **More → Storage**. [Lovable's backup page](https://docs.lovable.dev/features/database-backups) says the export is the whole database, including your users' accounts and password hashes, so users keep their passwords if it's restored into Supabase. It doesn't include uploaded files, which you also download from **More → Storage**, or your secrets and sign-in settings. You can export once a day, and only while the database is running. If your project uses [your own Supabase project](https://docs.lovable.dev/integrations/supabase) instead of Lovable's built-in backend, the data is already in your Supabase account.

In Bolt, the database runs on Supabase, and the way to take all of it is to claim it into your own Supabase account. That needs a Pro or Teams plan, and you need to own the Supabase organization you connected to Bolt. Click the database icon at the top, open **Advanced**, click **Claim**, and follow Supabase's prompts. [Bolt's Supabase page](https://support.bolt.new/integrations/supabase) says it then appears as a project in Supabase, and warns that Supabase's free plan pauses a database after a week of low activity. Claim rather than connecting Bolt to a new Supabase project, which Bolt warns replaces the connection and may lose data. Without claiming, you can [export rows](https://support.bolt.new/bolt-cloud/database/tables) table by table: open a table from the database icon, select its rows (the checkbox in the header row selects them all), click **Export**, and choose CSV or JSON. Bolt's docs don't describe a way to export the whole database as one file without claiming it.

In Replit, open the **Database** tool and make sure **Production Database** is selected, because your app's development database is a separate one. Open **My Data**, pick a table, open the ⋯ menu at its top right, and choose **Export all to .csv** (or .json, or .xlsx). Repeat for each table. [Replit's data page](https://docs.replit.com/features/data-and-storage/work-with-your-data) also gives a prompt you can paste into Agent to export every table as a CSV file. The only full backup in one file is a `pg_dump` from the Shell, which Replit calls an advanced procedure. If your app uses Replit Auth, your users sign in with Replit accounts, and [Replit's auth page](https://docs.replit.com/features/auth-and-identity/authentication) suggests Clerk for accounts that aren't tied to Replit.

To check it worked, open the files. Each CSV should have about the number of rows you expect, and a record you created in the live app recently should be in it, which is the check Replit's docs suggest. A Lovable export is a database archive that a spreadsheet can't open, so check that the file isn't empty, and have a developer restore it into a test Supabase project, as Lovable's docs advise. Keep every copy somewhere other than the platform.

## What moving the code doesn't give you

Having all four pieces doesn't mean your app runs anywhere else yet. As Lovable's [backup page](https://docs.lovable.dev/features/database-backups) says, "Moving a backend is developer work." Someone still has to set up hosting, restore the database, set up sign-in and secrets again, and replace whatever the builder provided, like Lovable's built-in AI features. Until then the builder still runs your app, and its subscription keeps billing. Lovable's [guide to hosting elsewhere](https://docs.lovable.dev/tips-tricks/external-deployment-hosting) notes that a code export or a domain change doesn't cancel anything.

## Where we can help

When you're ready to leave a builder, [vibe coding cleanup](/vibe-coding-cleanup/) moves your code out of the tool and onto hosting you control. For Lovable apps, we start from the code your project syncs to GitHub and its Supabase backend.

When we [take over an app](/app-rescue/), the first step is making sure you control the code, hosting, domain, and every account it depends on. If you'd rather see where you stand first, a [code audit](/code-audit/) reviews your code, configuration, and database schema, and scans for leaked secrets.

## Sources

All read on December 21, 2026.

- Lovable docs: [Sync your Lovable project with GitHub](https://docs.lovable.dev/integrations/github), [View and edit your project's code](https://docs.lovable.dev/features/code-mode), [Secrets](https://docs.lovable.dev/features/secrets), [Buy a domain through Lovable](https://docs.lovable.dev/features/custom-domain-buy), [Back up, restore, and export your project's database](https://docs.lovable.dev/features/database-backups), [Connect to Supabase](https://docs.lovable.dev/integrations/supabase), and [Deploy and migrate your Lovable app to your own hosting](https://docs.lovable.dev/tips-tricks/external-deployment-hosting)
- Bolt help center: [GitHub for version control](https://support.bolt.new/integrations/git), [Manage your projects](https://support.bolt.new/managing-projects/projects-files), [Secrets](https://support.bolt.new/bolt-cloud/database/secrets), [Purchase a domain through Bolt](https://support.bolt.new/bolt-cloud/domains/purchase), [Supabase for databases](https://support.bolt.new/integrations/supabase), and [Database tables](https://support.bolt.new/bolt-cloud/database/tables)
- Replit docs: [Using the Git pane](https://docs.replit.com/features/workspace-tools/git-interface), [Manually copy a project to another workspace](https://docs.replit.com/teams/identity-and-access-management/manually-copy-projects), [Secrets](https://docs.replit.com/core-concepts/project-editor/app-setup/secrets), [Purchase a domain](https://docs.replit.com/build/domain-purchasing), [Work with your data](https://docs.replit.com/features/data-and-storage/work-with-your-data), and [Replit Auth](https://docs.replit.com/features/auth-and-identity/authentication)
