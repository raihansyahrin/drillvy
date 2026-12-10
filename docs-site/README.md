# Drillvy documentation site

Public documentation for Drillvy, built with Astro Starlight from the documentation template. Source pages live in `pages/` (English at the root, Indonesian under `pages/id/`). `npm run build` copies them to `src/content/` and builds the site into `dist/`.

## Commands

- `npm ci` installs the locked dependencies.
- `npm run dev` runs a local preview.
- `npm run build` syncs the pages and builds the site. It reports unresolved internal links.
- `npm run security:scan` checks source and build output for secrets and personal data.

## Publishing rules

- The site is `noindex` until the owner decides to publish it. Remove the robots meta entry in `astro.config.mjs` only then.
- `site` in `src/site.config.mjs` stays unset until the public URL is known.
- Run `npm run build && npm run security:scan` before any push. Do not publish secrets, personal data, internal addresses, or private repository URLs.
- Each page needs an Indonesian mirror with the same slug under `pages/id/`.
