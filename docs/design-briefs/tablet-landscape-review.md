# Tablet and landscape review

Owner question: "ini mode landscape kayak gini? ga jelek kah?" and "jangan lupa ss tampilan ketika tablet".

Verdict in one line: on tablet the two-pane layout works, but content is small in a wide window, and the floating buttons and bottom bar cover card content in landscape.

## Setup

- Emulator `emulator-5554`, dev build (profile, arm64), sample data filled in Settings.
- Tablet: 1600x2560 at 280 dpi (914 x 1463 dp). Landscape: 2560x1600 (1463 x 914 dp).
- Phone landscape: native 1080x2400 at 420 dpi, turned sideways (about 914 x 411 dp).
- Model: Haiku 5.5 (claude-haiku-5-5), one agent, no workers.

## Why the layout switches

`windowSizeOf` in `lib/core/layout/window_size_helper.dart`: under 600 dp is compact, 600 to 839 is medium, 840 and up is expanded. The router shows `ActivityWorkspacePage` (list plus detail) only when expanded. So tablet portrait, tablet landscape, and phone landscape all get two panes.

## Tablet portrait (914 x 1463 dp)

![Home list](../screenshots/tablet/tablet-portrait-home.png)
![Grid view](../screenshots/tablet/tablet-portrait-grid.png)

- Good: two panes split cleanly. The list is readable. Grid shows two columns in the left pane.
- Bad: the right pane is empty until a card is tapped. The left pane is only about 290 dp wide, so a 2-column grid is tight.
- Detail and form content stop at 600 dp and sit to the left of the right pane. Empty space is on the right.
- Recommendation: keep two panes. Set the detail and form max width to about 640 dp and center it in the right pane. Show a short empty state with the same width.

![Filter sheet](../screenshots/tablet/tablet-portrait-filter.png)

- The filter sheet floats over both panes at about 1060 px wide. It is not tied to the list pane. Acceptable, but it looks detached.

![Detail](../screenshots/tablet/tablet-portrait-detail.png)
![New activity form](../screenshots/tablet/tablet-portrait-form.png)

- Detail and form are readable. The 600 dp cap leaves a clear gutter.

![Settings](../screenshots/tablet/tablet-portrait-settings.png)

- Settings uses the full width. Rows are very wide with short text. Recommendation: cap Settings at 600 dp too, like the other pages.

## Tablet landscape (1463 x 914 dp)

![Home](../screenshots/tablet/tablet-landscape-home.png)

- Bad: the list pane is about 600 px of 2560 px (about 290 dp). The bottom navigation bar covers the bottom of the last card (DH-101). This is the clearest defect seen.
- Good: the detail pane is wide enough to show the Accelerometer and Gyroscope blocks side by side.

![Detail](../screenshots/tablet/tablet-landscape-detail.png)
![Form](../screenshots/tablet/tablet-landscape-form.png)

- Detail and form are centered at about 1000 px wide with empty black space on both sides. Readable, but the sides look empty.
- The scroll-down button sits over the Gyroscope title. Minor.
- Recommendation: fix the bottom-bar overlap first (add bottom padding to the list equal to the bar height). Then keep the centered content width.

## Phone landscape (about 914 x 411 dp)

![Home](../screenshots/tablet/tablet-phone-landscape-home.png)
![Detail](../screenshots/tablet/tablet-phone-landscape-detail.png)
![Form](../screenshots/tablet/tablet-phone-landscape-form.png)

- Bad: the phone turned sideways gets the two-pane layout because its width is above 840 dp. The list pane is narrow and short.
- Bad: the orange add button covers the photo of the DH-105 card. The bottom bar covers the card bottoms. The scroll-down button covers form text.
- Good: detail content is readable once opened.
- Recommendation: use two panes only when height is at least 600 dp, or use one pane for phone landscape. Move the add button to the list pane's own bottom padding so it does not cover content.

## Summary of recommendations

1. Fix the bottom bar and floating buttons overlapping cards on all landscape sizes (top priority).
2. Center detail, form, and settings content at about 600 to 640 dp in the right pane (tablet portrait and landscape).
3. Keep two panes for tablets. For phone landscape, use a single pane or require at least 600 dp height.
4. Grid on tablet: 2 columns is fine in the left pane. Three columns would need a wider list pane, so keep 2.

## Not verified

- Dark theme only. Light theme and Indonesian text were not captured.
- Filter sheet interaction (apply, reset) was not tested.
- No physical tablet was tested. The physical phone RR8M905AWFT was not touched.
- Bottom-bar overlap is seen in the screenshots, but the exact padding value was not measured.
