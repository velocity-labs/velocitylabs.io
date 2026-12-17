---
layout: post
title: "Nocturnal: a free Mac app that keeps your Mac awake, and shows what woke it up"
author_id: 2
excerpt: >-
  Our first Mac app is on the Mac App Store. Nocturnal keeps your Mac awake for as long as you
  choose, shows what else is keeping it awake, and graphs how it slept overnight.
tags:
- apps
- mac
---

Our first Mac app, [Nocturnal](/apps/nocturnal/), is now on the [Mac App Store](https://apps.apple.com/us/app/nocturnal-keep-awake/id6835212854). It's free, with no ads, no accounts and no in-app purchases.

## Why we built it

Every Mac user hits this sooner or later: a long download, a build, a backup or a presentation, and the Mac falls asleep in the middle of it. Apps that keep your Mac awake have been around for years, and Nocturnal does that too. But we kept running into a second question that macOS doesn't answer well: why is my Mac *not* sleeping, and what woke it up while I was away?

macOS knows. It keeps a record of every sleep and wake, and of every app asking it to stay awake. It just doesn't show you any of it unless you're comfortable reading `pmset` output in Terminal. Nocturnal puts that in plain words in your menu bar.

## What it does

- **Keeps your Mac awake** until you stop it, for a set time from 15 minutes to 8 hours, or while an app you pick is running. You can keep the display on too, and keep the Mac awake with the lid closed when it's plugged in.
- **Shows what's keeping your Mac awake right now**: the apps playing audio, the terminal commands that asked it to stay up, and the system tasks doing the same.
- **Graphs the last 24 hours of sleep**, including the brief background wakes macOS never mentions. A Mac that looks asleep all night can wake up more than a hundred times for a few seconds each.
- **Explains each wake** in plain words, like "Lid opened" or "Scheduled maintenance (Power Nap)", and shows how much battery it used while asleep.

## Nothing leaves your Mac

Nocturnal has no analytics, no accounts and no servers. It runs in Apple's App Sandbox without permission to use the network, so it can't send anything anywhere. Its sleep history stays in its own folder on your Mac, for as long as you choose, and you can clear it from Settings. The full privacy policy is on [Nocturnal's page](/apps/nocturnal/#privacy).

## Get it

Nocturnal needs macOS 14 Sonoma or later. [Download it from the Mac App Store](https://apps.apple.com/us/app/nocturnal-keep-awake/id6835212854), and if something doesn't work the way you'd expect, or you'd like it to do something it doesn't, [let us know](/apps/nocturnal/#contact).
