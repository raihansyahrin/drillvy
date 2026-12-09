# Drillvy Brand Assets

Master vector sources live in `assets/brand/src/` on a 1024x1024 artboard (`#FC4C02` mark, `#000000` background):
- `logo-mark.svg`: transparent orange mark (`fill-rule="evenodd"`)
- `app-icon.svg`: opaque black + orange mark
- `silhouette.svg`: transparent white mark for Android monochrome and notifications

Regenerate all iOS, Android, splash, and preview PNGs:
```sh
bash tool/brand/generate.sh
```
