# SearXNG skin: design rules

The skin for `search.betlem.cloud`. `custom.css` implements this file; change
this file first when the direction changes.

## Intent

A search page you use many times a day. It should feel calm, fast to scan,
and clearly ours, without decoration that competes with the results. The
look comes from type, spacing and a single accent color.

## Principles

1. **Results first.** Titles are the strongest element on a results page.
   Nothing else (logo, tabs, sidebar) is louder.
2. **One accent.** Green marks interaction: focus, the selected tab, the
   search button, links outside results. Never used for large areas.
3. **Flat.** No cards around results, no shadows, no gradients, no blur.
   Separation comes from spacing; lines only where a region ends (header).
4. **Private by construction.** System fonts only, no web fonts, images or
   scripts from outside the instance.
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

Neutrals are graphite with a slight green cast, so the accent belongs to
them. Light background is pure white, not off-white.

Contrast: body and muted text meet WCAG AA on `--sk-bg` in both modes;
the light accent is dark enough for text on white, the dark accent is
light enough for text on `#0f1214`.

## Type

- Family: `system-ui` stack (Segoe UI Variable on Windows, SF on Apple,
  Roboto/Noto on Android and Linux). Monospace only for code.
- Wordmark: lowercase "hledání", 750 weight, tight tracking (-0.045em),
  `clamp(3rem, 7vw, 4.75rem)`. Text color, not accent.
- Result title 1.12rem / 600; snippet base size, line-height 1.55;
  URL 0.82rem; engine labels 0.75rem.

## Shape and motion

- Radius 14px for the search box and panels; 12px for the keyboard
  selection highlight on results.
- Focus: accent border plus a 3px soft accent ring. Focus-visible outline
  on every interactive element.
- Motion: 150 ms color and shadow transitions on hover and focus only.
  Nothing animates on load or scroll.

## Do not

- Cards, shadows, gradients, glows, blur, noise or dithering.
- Colored left borders as emphasis (the theme's own keyboard-selection
  border is the one exception).
- Extra fonts, icons from CDNs, emoji or sparkle glyphs.
- Uppercase eyebrow labels, pills, badges announcing anything.
- A second accent color.

## Files

- `custom.css`: the skin. Served from the theme's static folder.
- `skin-entrypoint.sh`: adds the `<link>` to `base.html` at container start.
- After changing either file: Deploy, then restart the `searxng` service
  (bind mounts keep the old file until the container restarts).
