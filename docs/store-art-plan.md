# Store art brief: what is generated, at what size, and with what prompt

This file is self-contained on purpose. A lane that has never seen this work
should be able to produce every remaining store asset from this document alone.

## Start here

- Repo: `RoidNet-Ai/prediabetesdiet`, working copy `/workspace/build/pd`, main
  branch. The app is prediabetesdiet: a prediabetes diet app with a plate
  builder, a 28-day plan, a glycemic index table, a log and a guide, in English
  and Arabic. Package `com.roidnet.prediabetesdiet`.
- The icon is done and lives in the app: `store/icon/source-1024.png`, cut into
  every size by `tools/make_icons.py`. Do not regenerate it unless asked.
- Six assets remain, listed below: two Play feature graphics (English, Arabic),
  two Apple product page headers (English, Arabic), two Apple search results
  assets (English, Arabic).
- **One instruction governs all of it: every asset is generated with the image
  model. Nothing here is drawn in code, assembled in a script, or faked with
  shapes and text. If a generation fails, generate again or report it; do not
  substitute code.** The only code in this pipeline is `tools/make_icons.py`,
  which cuts a generated picture into launcher sizes and invents nothing.
- Inspect each generated file at full size before it is committed, and again at
  25% zoom. A file whose pixels have not been looked at is not finished.
- The image quota is shared across every lane and is small. Generate one asset
  per call, in the order listed, and stop the moment a call returns a quota
  error: report which assets were produced and which were not. Do not retry in
  a loop.
- When the images are done: commit with a message naming each asset and the
  prompt used, push to main, and reply in issue #75 (`RoidNet-Ai/musa`) with the
  commit and what was produced. Nothing is uploaded to Play or App Store: the
  owner reviews first, and store records are his.

## What is generated

Nothing here is drawn in code. The icon is one image-model picture cut down by
`tools/make_icons.py`; the rest are single generations at their final size.

## Inventory and exact sizes

| Asset | Store | Size | Per locale | Count | Output path |
| --- | --- | --- | --- | --- | --- |
| App icon | both | 1024x1024 source | no | 1 | `store/icon/source-1024.png` |
| Listing icon | Play | 512x512 | no | 0 (cut from the source) | `store/icon/play-512.png` |
| Feature graphic | Play | 1024x500 | yes | 2 (en, ar) | `store/art/feature-{en,ar}.png` |
| Product page header | Apple | 3840x1646 | yes | 2 (en, ar) | `store/art/header-{en,ar}.png` |
| Search results asset | Apple | 3840x2560 | yes | 2 (en, ar) | `store/art/search-{en,ar}.png` |

Brand tokens, taken from the app's own palette (`lib/core/theme.dart`): paper
`#F6F3EC`, ink `#1A1712`, primary deep green `#12564A`, accent amber `#C0872B`.

## Rules that apply to every asset here

- Latin digits (0-9) only, in both languages, including any number on a label.
- No price, no "free", no trial wording anywhere in an image (Apple 2.3.7).
- No star ratings, no "best app", no award badges, no store badges.
- No OS chrome: no status bar, no clock, no battery, no gesture bar in any UI
  shown inside a device.
- Arabic is original Fusha, short and plain, not a translation of the English.
- The icon carries no text at all, and must read at 48 px.
- A generated asset is only accepted after its pixels are checked at final size
  and, for the icon, at 48 px.

## 1. Icon (tonight)

Prompt, 1024x1024:

> A single flat vector app icon for a prediabetes diet app. One clear symbol
> only: a round white plate seen from above, with a single green leaf lying on
> it. Deep green background (#12564A), flat and uniform edge to edge, no
> gradient, no vignette, no shadow. The plate sits centred and fills about 66%
> of the canvas, leaving generous empty margin all round. Two colours plus
> white, crisp edges, no text, no letters, no numbers, no border, no rounded
> corner mask. Store icon, flat design, legible at 48 pixels.

Then `python3 tools/make_icons.py store/icon/source-1024.png`, and check the
48 px mipmap, the 192 px icon and the adaptive foreground over its background
before committing.

## 2. Play feature graphic (1024x500, per language)

Input references: the app icon source (1024) and one clean home screenshot
(`store/frames/` capture of Today, ads off, English for `en`, Arabic for `ar`).

Prompt skeleton (fill the headline per language):

> A 1024x500 Google Play feature graphic for a prediabetes diet app. Left 40%:
> flat paper background (#F6F3EC) with generous negative space, holding the
> headline "[HEADLINE]" in a bold modern sans, ink (#1A1712), with a small amber
> (#C0872B) rule above it. Right 60%: a clean phone showing the app's plate
> screen, tilted slightly, with three fresh foods (tomato and cucumber, whole
> grain bread, eggs) floating beside it at real scale with soft shadows, on a
> deep green (#12564A) field that meets the paper in a soft curve. Studio
> lighting, shallow depth of field. No price, no "free", no star ratings, no
> badges, no store logos, no OS status bar on the phone, Latin digits only.

Headlines (2-4 words, benefit first, no keyword stuffing):

- en: "Build a plate that works"
- ar: "طبقك بأيدٍ أمينة" (verify it reads as Fusha, not a calque)

## 3. Apple product page header (3840x1646, per language)

> A 3840x1646 App Store product page header for a prediabetes diet app. Deep
> green (#12564A) field with a soft paper (#F6F3EC) arc across the lower third.
> A single phone, upright, centred left of the middle, showing the app's Today
> screen with the plate card; to its right, a shallow arrangement of fresh
> whole foods (leafy greens, bell pepper, brown rice, tofu) at real scale with
> soft contact shadows. No text anywhere, no logo, no badge, no OS chrome, no
> numbers. Clean studio light, generous empty space at the top and bottom for
> the store's own overlay.

Apple overlays the app name and subtitle itself, so this asset carries no words.

## 4. Apple search results asset (3840x2560, per language)

> A 3840x2560 App Store search results asset for a prediabetes diet app. Paper
> (#F6F3EC) background, one plate seen from above at the centre-left with a
> single green leaf on it, deep green (#12564A) accents, two or three fresh
> foods arranged around it with soft shadows. Flat, calm, high contrast. No
> text, no logo, no badge, no numbers, no OS chrome.

Same as the header: Apple draws the words.

## Verification before any of these is used

1. Open the generated file and check its exact pixel size with a tool, not by
   eye: `python3 -c "from PIL import Image;print(Image.open(p).size)"`.
2. Look at it at final size and at 25% zoom. Text must be legible at 25% or be
   removed; the icon must read at 48 px.
3. Arabic assets: confirm the shaping is correct (letters joined, RTL order) by
   reading the rendered image, not the prompt.
4. No price/free/trial wording, no ratings, no badges, no OS chrome. If a
   generation adds one, it is regenerated, not cropped around.
5. Record in the commit message what was generated, with which prompt, and what
   the check showed.

## Where the files go, and how they are checked

```
store/icon/source-1024.png       the generated icon (already in the repo)
store/icon/play-512.png          Play listing icon, cut by make_icons.py
store/art/feature-en.png         1024x500
store/art/feature-ar.png         1024x500
store/art/header-en.png          3840x1646
store/art/header-ar.png          3840x1646
store/art/search-en.png          3840x2560
store/art/search-ar.png          3840x2560
```

Exact size check, one line per file:

```
python3 -c "from PIL import Image;import sys;[print(p, Image.open(p).size) for p in sys.argv[1:]]" store/art/*.png
```

A file whose printed size is not the size in the table above is regenerated, not
resized: these are single generations at final size, and a resize softens text.

The existing store screenshots (`store/screenshots/play/{en,ar}/01..08.png` at
1080x1920 and `store/screenshots/apple/{en,ar}/01..10.png` at 1290x2796) are
built from real captures by `store/make_frames.py`. That pipeline is separate
and already done; this brief is only the six generated assets and the icon.
