# Handoff: Drillvy UI redesign session (2026-12-09)

Read this first in the new session. Reply in short Indonesian (owner rules in ~/.claude/CLAUDE.md). Branch `feat/apple-wave1`, not pushed, not merged.

## State (verified by the lead, not only by workers)
- HEAD `ff6a2a2` + splash commit on top. `flutter analyze` clean, `flutter test` = 463 passed (run 2026-12-09 after round 4).
- Commits: 5496a07 / c829a19 (Apple wave 1), 00dd7f4 (LAW v3 Strava palette, kit widgets, Iconoir, Batch B), 4188451 (animated splash), 9b79608 (status pill, per-mode titles), c8f1d79 (brand icons), ff6a2a2 (round 4: read-only detail, filter, thumbnails, disabled Kirim, bubble level, warm sheets/dialogs).
- Device: Samsung SM-A507FN (adb id RR8M905AWFT, package com.drillvy.app.dev), run with `flutter run -d RR8M905AWFT --no-resident`. iPhone builds in Xcode but Flutter cannot attach until Local Network permission is granted to the terminal.
- Measured on device (profile, older code, 9 items): cold start 2.47 s, scroll p50..p99 16.7..16.9 ms (60 fps), form scroll p99 33 ms, PSS ~241 MB. Not measured: 10,000 items on device, iOS jank, the new round-4 code.

## Design decisions (final unless the owner changes them)
- Palette = Strava: black, cards #141414/#1C1C1C, orange #FC4C02, text on orange BLACK (6.4:1; owner accepted <7:1 for the orange pair only), light theme equal. Font Plus Jakarta Sans only (no serif). Icons Iconoir (iconoir_flutter 7.12.2, flutter_svg 2.5.0, pinned), only through lib/core/widgets AppIcon.
- Kit in lib/core/widgets (AppButton, AppCard, AppDialog, AppBottomSheet, AppSnackbar, AppSkeleton, AppIcon, AppSheetRow, AppFieldTile); guard tests forbid raw Material dialogs/buttons/icons.
- Flow: list (tabs Offline/Online, caption Draf/Terkirim with info button left and filter button right) -> card opens READ-ONLY detail (/activity/:id) with Ubah (/activity/:id/edit) and Hapus (confirm dialog + undo); submitted detail has no buttons. Form: Tanggal first, then Hole ID (suggestion chip from last Hole ID), sensors (bubble level + bars), photo (ONE photo), status (bottom sheet), Simpan draf above Kirim at the end of the scroll; Kirim truly disabled until 6/6 with a tappable caption. No required-error texts. Silent autosave (no button state).
- Card: thumbnail, Hole ID, date `EEE, d MMM y`, status pill Complete/Not Complete, chevron; no delete, no Draf/Terkirim label.
- Brand: D symbol, master SVG in assets/brand/src, regenerate with `bash tool/brand/generate.sh` (full run rewrites app icons; the splash part is step 4b).

## Open follow-ups (from the last device look, batch them in ONE round)
1. Card date is cut off ("Wed, 9 Dec" without the year) when the "Not Complete" pill is wide at 360 dp: shrink thumbnail/gaps/pill padding so Hole ID + full date + pill + chevron always fit (never ellipsize the pill).
2. Detail "Hapus" is a pink TEXT button; make it a destructive button with a background (red fill or red outline), consistent with the dialog kit; check the detail header chip is not clipped under the app bar at scroll top.
3. Not yet seen on device after round 4: filter sheet, new-activity form, status/date/photo sheets, dialogs, splash gradient + animation, tablet split view for the new detail route.
4. Cold start 2.47 s on the A50: profile and optimize (splash gate, bootstrap, first frame). Measure 10,000 items on device. iOS jank needs Local Network permission for the terminal.
5. Extra ideas owner asked/answered: pull-to-refresh not needed (live Drift streams); multi photos NOT supported (single photoPath column; would need a migration); optional rule "confirm when submitting Not Complete" (not implemented, owner undecided).
6. Dev data on the phone has twin records (DH-104 x3, DH-106 x3) created by an old stale-Hole-ID bug (fixed); inline duplicate warning appears only when Hole ID/date change.
7. Uncommitted/untracked on purpose: design-scripts/, *.figcraft, drillvy-proposal-v3.figcraft (old FigCraft experiments, safe to delete), assets of the logo AI source live outside the repo.

## How we work (token savings, owner approved)
- ONE implementation worker + ONE tests worker per round, never 3-4 areas; collect all feedback into one list first; tests first (different agent), no commits by workers (lead commits by path: lib test pubspec.* l10n; assets/ios/android only for brand work).
- Models: Codex hit its weekly limit until 2026-12-11 16:02 WIB, Antigravity Hydrogen hit its quota; the owner chose Claude Haiku 5.5 via the Agent tool (model: haiku) for all workers. Report the model per worker.
- Briefs go in files written with the Write tool, not in Bash heredocs. NEVER put the text "flutter build apk/ios" in a Bash command: the global hook app-store-compliance-guard treats it as a store submit and dumps ~15k tokens of unrelated findings. The owner approved a scoped wrapper (~/.claude/hooks/app-store-compliance-guard-scoped.sh, registered in ~/.claude/settings.json): it skips the scan only for debug/profile flutter builds; release/store commands still go through the original guard.
- Never weaken committed tests: when behavior moves, keep every assertion and list the edit before -> after. One real gap was fixed by the lead: accessibility of Hapus/Ubah (>= 56 dp + labels) now has a test on the detail screen.
- Keep chat replies <= 8 lines, details in files; screenshots only when needed; filter command output with grep/tail.

## Useful paths
- Law and briefs: docs/design-briefs/law-v3.md, round4.md, round4-green.md, approved-preview-v2.png.
- README.md of the project describes real behavior (offline-first, 800 ms autosave, 4 s undo, photo < 100,000 bytes, Submit needs 6 fields).
