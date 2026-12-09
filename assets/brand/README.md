# Drillvy Brand Assets

Master vector sources live in `assets/brand/src/` on a 1024x1024 artboard (`#FC4C02` mark, `#000000` base with soft `#FC4C02` radial glow):
- `logo-mark.svg`: transparent orange mark (`fill-rule="evenodd"`)
- `app-icon.svg`: gradient background + orange mark (opaque, no alpha)
- `app-icon-bg.svg`: gradient background only (Android adaptive icon background)
- `silhouette.svg`: transparent white mark for Android monochrome and notifications

Note: Android 12+ splash icon background stays solid `#000000` (platform API limit).

Regenerate all iOS, Android, splash, and preview PNGs:
```sh
bash tool/brand/generate.sh
```

Light splash: `splash-bg-light.png` (white base, soft `#FC4C02` glow at 16% and 7%) is not made by generate.sh. Rebuild it with the same headless Chrome call as splash-bg.png, then run `dart run flutter_native_splash:create`.
