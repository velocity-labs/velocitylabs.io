# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Velocity Labs company website and blog. Hybrid architecture: Jekyll 4.3 generates static HTML into `_site/`, and Sinatra 4.0 (main.rb) serves those files while handling dynamic routes (contact form). Runs on Ruby 4.0.10, deployed to Heroku via Puma 8. Assets compiled by Vite (via `jekyll-vite` gem).

## Development Commands

```bash
# Install dependencies
bundle install
yarn install  # Use yarn, not npm

# Package management — always use yarn (not npm)
yarn add <package>           # add a dependency
yarn add -D <package>        # add a dev dependency
yarn remove <package>        # remove a dependency

# Dependency cooldown: only adopt versions published at least 14 days ago
# (gems, npm packages, Ruby, Bundler, GitHub Actions). Pin anything newer,
# including transitive deps (Gemfile constraints / package.json "resolutions").
bin/check-cooldown           # verify Gemfile.lock + yarn.lock (also runs in CI); exact versions adopted early go in config/cooldown-exceptions.yml
bin/check-audit              # known vulnerabilities with an adoptable fix (also runs in CI)
yarn install --ignore-scripts  # install scripts are a supply-chain vector
bin/check-links              # check every link on the live site (also runs monthly)
bin/check-links http://localhost:3000  # or on a local build, before it ships
bin/check-versions           # are the code audit pages' version panels current? (also runs monthly)

# Local development — use two terminals
# Terminal 1: watchexec rebuilds _site/ on changes (brew install watchexec)
watchexec -e md,html,yml,yaml,scss,css,js,rb,json \
  --ignore _site --ignore node_modules --ignore public --ignore .jekyll-cache \
  -- jekyll build --trace
# Terminal 2: Puma serves at http://localhost:3000
bundle exec puma -t 5:5 -p 3000
# Note: don't use `jekyll build --watch` — the listen gem is unreliable on macOS
# and causes rebuild loops with the jekyll-vite plugin

# One-off build
jekyll build --trace

# Claude Code jekyll build (RVM doesn't auto-switch in subshells, and it
# doesn't recognize a bare "4.0.10" in .ruby-version, so pick the Ruby explicitly)
env -i HOME="$HOME" PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" LANG="en_US.UTF-8" LC_ALL="en_US.UTF-8" bash -l -c 'rvm use "ruby-$(cat .ruby-version)" >/dev/null && bundle exec jekyll build --trace'
```

Tests: `bundle exec rake test` (Minitest + Rack::Test in `test/`, after a `jekyll build`). They cover the contact form (anti-spam, reCAPTCHA, the Resend request), redirects and headers, with network calls faked; every URL in the old site's sitemap (`test/fixtures/sitemaps/`); the post sources in `test/posts_test.rb` (CI builds without `--future`, so a scheduled post is checked there before it is built); and the built pages in `test/site_test.rb` (one h1, a title and a description per page, internal links and anchors that resolve, lists that match `_data/services.yml`, the Markdown copies and `llms.txt`). CI runs them on every push. No linter is configured.

## Architecture

```
Request → config.ru → main.rb (Sinatra) → serves _site/ static files
                                         → GET  /form-token (HMAC-signed CSRF token)
                                         → POST /contact-form (6-layer anti-spam)
                                         → legacy URL redirects
```

Moved pages get one 301 each from the `MovedPages` middleware in main.rb, driven by `config/redirects.yml` (both slash forms, query string kept, and `.md` copies where the new page has one).

- **_config.yml** — Jekyll config: permalink structure (`/blog/:year/:month/:day/:title/`), pagination (10/page), Vite settings, company metadata available as Liquid variables (`site.company.*`)
- **main.rb** — Sinatra app: catch-all route serves from `_site/`, contact form with HMAC-signed CSRF tokens (stateless, not session-based — see `thoughts/shared/learnings/2026-02-25-csrf-session-race-condition.md`), Rack::Attack rate limiting
- **vite.config.mjs** / **config/vite.json** — Vite asset pipeline config; source in `_frontend/`, built during `jekyll build` into `_site/vite/`
- **_frontend/** — The Orbit design (no Bootstrap). `stylesheets/orbit.scss` pulls in the partials in `stylesheets/orbit/` (tokens, shell, one per block, prose, motion). `entrypoints/application.js` runs on every page (`javascripts/site/`: cookie consent, menu, reveals, starfield, scroll effects, the portfolio's technology filter; the contact form loads on demand); `entrypoints/home.js` adds the hero orbit (`javascripts/home/orbit.js`) on the home layout only. Scroll effects share one loop (`javascripts/lib/frame.js`). Elements animate in via `data-reveal` attributes, hidden under the `.motion` class that `_layouts/base.html` sets before first paint
- **_plugins/** — Custom Jekyll plugins: `seo.rb` maps `author_id` and default images for jekyll-seo-tag and jekyll-feed, `markdown_export.rb` writes a Markdown copy of each indexable page (`/path.md`) plus `/llms-full.txt` for AI tools, `pullquote.rb` is the `{% pullquote %}` tag in old posts
- **_layouts/base.html** — The shell (starfield, header, footer, cookie banner) around every page. Uses Vite Liquid tags: `{% vite_client_tag %}`, `{% vite_stylesheet_tag application %}` in head; `{% vite_javascript_tag application %}` (and `home` on the home layout) in `_includes/_scripts.html`. Other layouts: `home`, `service` (service pages, whose contact form sends the page's service instead of asking), `page` (inner pages; `bands: true` when the content brings its own sections, like the portfolio), `blog`, `post`. The 404 uses `base` directly. Shared blocks are in `_includes/blocks/`, home sections in `_includes/home/`, the shell in `_includes/site/`

## Key Data-Driven Content

- `_data/services.yml` — The services, in order. One list drives the home services section, the hero planets, the footer, the contact form's options and the "Need" line `main.rb` adds to contact emails
- `_data/projects.yml` — Portfolio projects. Those with a `slug` get a card, in file order (the home page picks its featured project and cases by slug in `index.html` front matter, service pages in their work bands); the rest are listed alphabetically as earlier work. Technology pills link to `/portfolio/?tech=<slug>`, which `javascripts/site/tech-filter.js` filters. A project with `case_study` (plus `case_line`, `case_summary`, `case_image`) is listed on `/case-studies/` and links to its study from its cards; studies live in `portfolio/<slug>.html` (page layout with `project:`, which puts its technologies in the hero, and a vertical timeline styled in `orbit/_case.scss`), and service pages show one with `blocks/study-band.html`. Keep studies general: public facts only, no internals of the client's app
- `_data/extensions.yml` — The browser extensions (velocity-labs/browser-extensions). Drives the cards on `/extensions/` and each extension's page (`extensions/<id>.html`, `extension` layout: what it does, screenshots in `images/extensions/<id>/`, how to use it, `#privacy` (the privacy policy URL the store listings give) and a support form). The form sends the extension and a browser from `_data/support_browsers.yml`; `main.rb` adds both to the email. Set each `stores` URL as a listing goes live. Keep each `privacy` list true to the extension's PRIVACY.md
- `_data/apps.yml` — Installable apps (Mac first: Nocturnal, velocity-labs/nocturnal, added 2026-11-15). Drives the cards on `/apps/` (`blocks/app-cards.html`, styled like the extension cards) and each app's page (`apps/<id>.html`, `app` layout: what it does, screenshots in `images/apps/<id>/` when there are any, how to use it, `#privacy` and a support form at `#contact` that sends the app; `main.rb` adds it to the email). The apps' About windows link to `/apps/<id>/`, `#privacy` and `#contact`, so keep those. Set `store` when the App Store listing goes live, with Apple's badge in `images/apps/badges/mac-app-store.svg`. Keep each `privacy` list true to the app
- `_data/people.yml` — Team members (partners on the home page, author cards on posts)
- `_data/testimonials.yml` — Client quotes; quote bands look one up by `id`
- `_data/technologies.yml` — "The tools we build with" row on the home page (icon = SVG in `_includes/devicons/`, sources in `SOURCES.txt` there; color = hover brand color)

## Blog Posts

Create as `_posts/YYYY-MM-DD-slug.md` with YAML front matter: `layout: post`, `title`, `author_id` (an id in `_data/people.yml`), `excerpt`, `tags`; optional `noindex: true`. To schedule a post, date its filename in the future and merge it: the build leaves it out (`future: false`) until midnight Arizona time on that date (`timezone: America/Phoenix` in `_config.yml`; Heroku and CI run in UTC), and `publish-scheduled-posts.yml` rebuilds the site that day. Preview scheduled posts locally with `jekyll build --future`, and only link from a post to posts that are live by its date: dated on or before it, or on or before today when revising an older post. When you revise a post, add `last_modified_at: YYYY-MM-DD` to its front matter: jekyll-seo-tag reports it as the post's dateModified, jekyll-sitemap as its lastmod and jekyll-feed as its updated date. Older posts' Bootstrap and WordPress markup is styled in `_frontend/stylesheets/orbit/_legacy.scss`, and highlighted code in `_code.scss`.

Give every new post its own share card, the image link previews and feed readers show: once the title is final, run `bin/share-card _posts/YYYY-MM-DD-slug.md`. It renders `images/share/posts/<file name>.png` (1200x630) in headless Chrome with the site's fonts (run `yarn install --frozen-lockfile --ignore-scripts` first), and adds the `image:` block (`path`, `width`, `height`, and the title as `alt`) to the front matter. Run it again whenever the title changes. A post may set a hand-made 1200x630 PNG in the same `image:` shape instead (`--replace` swaps one out for a generated card). `test/posts_test.rb` fails a post dated 2027-01-05 or later without its own image, or whose card shows an older title. Don't put an image in the post body.

`test/posts_test.rb` checks the mechanical rules on every post in `_posts/`, scheduled ones included: a name like `YYYY-MM-DD-slug.md`, the front matter above with `tags` as a list, an `excerpt` of 160 characters or fewer on posts from 2026-11-24 (it is the meta description), no `[PLACEHOLDER]` left, and links only to posts that exist and are dated on or before the later of the post's date and today (the date in Arizona, as the build takes it), so no post links to one that isn't live yet. The habits it can't judge, before a post's PR:

- The first paragraph answers the title in two or three sentences.
- `##` headings are phrased the way a reader would ask or search.
- Every number and incident links to a source you opened.
- No invented statistics, client stories or prices. What only the author knows stays a `[PLACEHOLDER]` until they fill it in; CI fails while one is left, and Heroku won't deploy a failing commit (GitHub doesn't block the merge).
- Run the avoid-ai-writing skill in detect mode (`--voice technical`) and fix what it flags.

## Deployment and CI

Heroku (app `velocitylabs`) auto-deploys `main` from GitHub, but only after CI passes ("Wait for CI to pass"). A commit with no checks stays pending and never deploys, so `.github/workflows/ci.yml` runs on every push: the dependency cooldown check, a vulnerability audit (`bin/check-audit`: report only, it never fails the build, so an advisory can't block an unrelated deploy), a full site build, and the app tests. `heroku rollback` restores the previous release if a deploy misbehaves.

- `.github/workflows/link-check.yml` runs `bin/check-links` monthly and keeps a `link-check` issue open while dead links exist
- `.github/workflows/security-audit.yml` runs `bin/check-audit` daily and is the alarm for known vulnerabilities: it keeps a `security-audit` issue open while an advisory has a fix that's cleared the cooldown
- `.github/workflows/version-check.yml` runs `bin/check-versions` monthly against the version panels on the code audit pages (`_data/versions/`) and keeps a `version-check` issue open while one needs updating
- `.github/workflows/publish-scheduled-posts.yml` runs at 7am, 11am and 3pm Arizona time (GitHub often starts it hours late): when a post in `_posts/` dated today or in the last 14 days isn't live on the site yet, it pushes an empty "Publish: <title>" commit to `main` with a write deploy key (the `PUBLISH_DEPLOY_KEY` secret), so CI and Heroku's auto-deploy publish it, then waits for the deploy and checks the post is live. A failed run opens a `publish-failed` issue. No Heroku credentials: a Heroku token that can start builds would reach every app on its account
- Uptime is monitored in GlitchTip (since 2026-12-01): the home page (expects "Velocity Labs") and `GET /up` in main.rb (the app server, plain "OK"). The http redirect and certificate expiry are no longer checked (Heroku renews the certificate)
- No Dependabot: update dependencies by hand (`bundle update --conservative`, `yarn upgrade`), keeping to the cooldown that `bin/check-cooldown` enforces in CI; `package.json` "resolutions" pins need manual review
- `SecurityHeaders` in main.rb sets security headers and caching (hashed `/vite/assets/*` cached a year). HSTS is one year (`max-age=31536000`, raised from one day on 2026-11-12)
- Always compare against `origin/main` (`git fetch` first) before branching or merging; local `main` can be stale. The default branch was `master` until 2026-10-30

## Environment Variables (production)

`SESSION_SECRET` (HMAC form token signing; sessions are disabled so the site sets no cookies of its own), `RESEND_API_KEY` (contact form email; optional `CONTACT_FORM_FROM` overrides the sender), `RECAPTCHA_SECRET_KEY`, `ANTHROPIC_API_KEY` (contact form spam screen in `lib/spam_screen.rb`: messages it calls spam go to spam@velocitylabs.io with "[Quarantined]" in the subject; without the key every message is delivered as before. `bin/screen-eval <dir of .eml>` checks it against sample messages)
