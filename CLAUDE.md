# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
npm install                                  # install dependencies
npm run build                                # build static site into _site/
npx @11ty/eleventy --serve --port=8081       # local dev server (npm run dev uses default port 8080)
npm test                                     # vitest run (tests/**/*.test.js)
npx vitest run tests/newsletter-submit.test.js -t "validateLink"   # single file / single test
npm run lint                                 # eslint on assets/newsletter-submit.js and tests/
npm run build:local:docker                   # build and run via Docker on 127.0.0.1:8081
```

CI (`.github/workflows/build.yaml`) runs `npm ci && npm run lint && npm test && npm run build` on push to `main`, so lint and tests must pass before merging. When working as an agent here, code changes must be linted and covered by unit tests before committing. ESLint only covers the files listed in `eslint.config.mjs`; add new JS files there if they should be linted.

Node version: 22.22.0 (`.node-version`). `package.json` uses `"type": "module"`.

## Architecture

Static site built with [Eleventy 3](https://www.11ty.dev/) and [`@x-govuk/govuk-eleventy-plugin`](https://x-govuk.github.io/govuk-eleventy-plugin/) v9, which supplies GOV.UK Design System layouts (`page.njk` etc.), header/footer and Sass compilation. Content is Markdown, with Nunjucks as the template engine for Markdown, HTML and data files (set in `.eleventy.js`).

- `.eleventy.js` — plugin options (header logo, footer text, `stylesheets: ["/assets/application.css"]`) and passthrough copies (`assets/`, special-interest presentation PNGs). The custom stylesheet entry was accidentally dropped once (restored in #175), so keep it when editing plugin options.
- `assets/application.scss` — site Sass entry point; configures `govuk-frontend` via `@use "pkg:govuk-frontend/..."` and is compiled by the plugin to `/assets/application.css`.
- `_includes/` — Nunjucks partials (cookie banner, nomination form).
- Root `.md`/`.njk` files are top-level pages; `blog/YYYY/MM/*.md` are posts (front matter: `layout: page.njk`, `tags: post`, `date`, `excerpt`, `author`), listed by `blog/index.njk`; `special-interest/` holds SIG pages and slides.
- `.eleventyignore` excludes non-content files (README, docs, etc.) from the build.

### Newsletter submission feature

The only substantial JavaScript in the repo; full design notes are in `docs/README.md`. It spans several pieces:

1. `newsletter-submit.njk` / `newsletter-submit-preview.njk` — form page and no-JS fallback preview page (pre-fills a GitHub new-issue URL).
2. `assets/newsletter-submit.js` — browser ES module that drives the GitHub OAuth Device Flow; exports pure helpers (validation, payload/issue formatting) that `tests/newsletter-submit.test.js` imports directly.
3. `cloudflare-worker/worker.js` — CORS proxy for `github.com/login/*` endpoints plus a `/dispatch` route that checks org membership and fires `repository_dispatch` with a GitHub App token. It is deployed by `.github/workflows/deploy-cloudflare-worker.yaml` on changes under `cloudflare-worker/`, and allowed origins are hard-coded in `ALLOWED_ORIGINS`.
4. `.github/workflows/newsletter-dispatch.yaml` — on `newsletter-submission` dispatch, creates a sanitised issue in the private `community-space` repo.

Changing the payload shape means updating the JS module, the worker, the workflow and the tests together.

## Deployment

Push to `main` → GitHub Actions builds, copies `_site/assets/favicon.*` into `_site/assets/images/`, and deploys `_site` to the `gh-pages` branch (custom domain `www.uk-x-gov-software-community.org.uk`, also served at https://uk-x-gov-software-community.github.io).
