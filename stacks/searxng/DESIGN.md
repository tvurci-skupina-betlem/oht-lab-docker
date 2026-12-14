# SearXNG skin: design rules

The skin for `search.betlem.cloud`. `custom.css` implements this file; change
this file first when the direction changes.

## Intent

A search page you use many times a day. It should feel calm, fast to scan,
and clearly ours, without decoration that competes with the results. The
look comes from type, spacing and a single accent color.

The start page is the one place with atmosphere: a field of identical dots
(anonymity: you are one of many, nobody stands out), brighter along a
stylised Vltava (Prague, home), with a slow current of accent dots flowing
north (calm, things keep running safely). The wordmark nods to the wide,
spaced titles of *The Secret Life of Walter Mitty*.

## Principles

1. **Results first.** Titles are the strongest element on a results page.
   Nothing else (logo, tabs, sidebar) is louder.
2. **One accent.** Green marks interaction: focus, the selected tab, the
   search button, links outside results. Never used for large areas; the
   only decorative use is the river current, as single dots.
3. **Flat.** No cards around results, no shadows, no gradients, no blur.
   Separation comes from spacing; lines only where a region ends (header).
4. **Private by construction.** Nothing loads from outside the instance:
   no web font services, CDNs, images or scripts. A font file served by
   the instance itself is fine.
5. **Override tokens, not layout.** Restyle through the theme's
   `--color-*` variables and a small set of rules, so upgrades rarely break.
6. **Light and dark are equal.** Every token has both values; `auto`
   follows the OS.

## Tokens

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `--sk-bg` | `#ffffff` | `#0f1214` | page |
| `--sk-surface` | `#f3f5f4` | `#171b1e` | search box, inputs, answers |
| `--sk-surface-2` | `#e9edeb` | `#1f2428` | hover, badges |
| `--sk-line` | `#dfe4e1` | `#2a3035` | borders, header rule |
| `--sk-text` | `#14181a` | `#e6e9e7` | titles, wordmark, highlights |
| `--sk-text-2` | `#3a4246` | `#c3c9c6` | body text, snippets |
| `--sk-muted` | `#5f6a6e` | `#8d989c` | meta, engines, placeholders |
| `--sk-accent` | `#2f7a12` | `#b3ec5f` | interaction only |
| `--sk-url` | `#2f6b1a` | `#a6cf7c` | result URL path |
| `--sk-visited` | `#6b5a8e` | `#b9a9d9` | visited result titles |
| `--sk-dot` | `#14181a2e` | `#e6e9e72b` | backdrop dots |

Neutrals are graphite with a slight green cast, so the accent belongs to
them. Light background is pure white, not off-white.

Contrast: body and muted text meet WCAG AA on `--sk-bg` in both modes;
the light accent is dark enough for text on white, the dark accent is
light enough for text on `#0f1214`.

## Type

- Text: `system-ui` stack (Segoe UI Variable on Windows, SF on Apple,
  Roboto/Noto on Android and Linux). Monospace only for code.
- Display: Montserrat (variable, OFL), self-hosted in `fonts/`, subset to
  Latin plus Czech and Slovak letters. Used for the wordmark only; a wide
  geometric face reads worse at result sizes.
- Wordmark: uppercase "HLEDÁNÍ", 600 weight, wide tracking (0.14em),
  `clamp(2.4rem, 6vw, 4rem)`, in `--sk-text-2` (one step softer than
  titles). Text color, not accent.
- Result title 1.12rem / 600; snippet base size, line-height 1.55;
  URL 0.82rem; engine labels 0.75rem.

## Shape and motion

- Radius 14px for the search box and panels; 12px for the keyboard
  selection highlight on results.
- Focus: accent border plus a 3px soft accent ring. Focus-visible outline
  on every interactive element.
- Motion: 150 ms color and shadow transitions on hover and focus. The one
  ambient animation is the river current on the start page: two pulses,
  32 s per pass, SVG mask only (no script). It is off under
  `prefers-reduced-motion`. Nothing animates on scroll; results pages have
  no backdrop.

## Backdrop

- 18 px dot grid, dot radius about 1 px, on the start page only.
- Field fades in toward the bottom (strongest at the bottom edge, gone by
  85% height), the way search.brave.com does it.
- The river is a fixed path in a 1600×1000 box, scaled to cover; it runs
  from the south, passes behind the search box (the old town) and loops
  east and back north like the Vltava around Holešovice.
- Change shape or timing in the SVG masks in `custom.css`; keep the path
  identical in both masks.

## Do not

- Cards, shadows, gradients, glows, blur or noise. The dot grid is the one
  texture; do not add a second.
- Colored left borders as emphasis (the theme's own keyboard-selection
  border is the one exception).
- Fonts beyond the system stack and Montserrat, icons from CDNs, emoji or
  sparkle glyphs.
- Uppercase eyebrow labels, pills, badges announcing anything.
- A second accent color.

## Files

- `custom.css`: the skin. Served from the theme's static folder.
- `fonts/`: Montserrat subsets and their license, served as
  `static/themes/simple/skin-fonts/`.
- `skin-entrypoint.sh`: adds the `<link>` to `base.html` at container start.
- After changing either file: Deploy, then restart the `searxng` service
  (bind mounts keep the old file until the container restarts).
