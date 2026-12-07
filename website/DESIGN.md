# DevDeck website design

Built with the tasteskill kit (system.css, motion, layout), dealt for a
software page: the centred hero, palette blue-black-cornflower, Geist and
Geist Mono, soft radius, the mega nav, the type close and column footer, one
ground throughout, arrow buttons, the initial mark and one moment
(word-highlight on the privacy statement).

The page shows only the product: real iPhone simulator and Mac app
screenshots and the screen recording in the hero. Every section is one
screen tall at 1440x900, with equal left and right edges on a 12-column grid.
Dark only, like the app.

Static HTML and CSS. Fonts are self-hosted in `assets/fonts`, so the site
makes no third-party requests. The kit's files in `assets/` (system.css,
system.js, motion, layout, ui, moments, backgrounds, icons) are copied as they
are and never edited; page CSS lives in each page's `<style>`.

## Color

| Token | Value | Role |
| --- | --- | --- |
| `--p-bg` | `#0a0d14` | Page ground |
| `--p-surface` | `#131824` | Cards |
| `--p-ink` | `#e9edf3` | Text, 7:1 or more |
| `--p-muted` | `#8891a1` | Labels and meta only |
| `--p-action` | `#5ab9fc` | The one filled button, links, focus |
| `--ground-*` | `#13254a`, `#1d4f8f` | Lit panels: the app's deck navy and blue |

No violet. Color otherwise comes from the screenshots.

## Type

Geist for headings (500, tight tracking) and text (400, 500 for labels and
buttons); Geist Mono for the script sample. Sizes come from system.css.

## Sections (index.html)

hero (video in a lit frame), 15 buttons (deck screenshot), scripts (Mac app),
kiosk (kiosk screenshot; the portrait one on phones), privacy statement
(the moment), pairing (portrait deck), questions, download (tool icons and
kiosk portrait), close and footer.

## Checks

Run from `website/` with `CHROME_PATH` set to a Chrome or Chromium:

```
node ~/.claude/skills/design-taste-frontend/assets/layout/check.mjs --url index.html --profile .taste-skill/chrome-check --sizes 1440x900,1024x768,820x1180,768x1024,390x844
node ~/.claude/skills/design-taste-frontend/scripts/copy-lint.mjs index.html --kind software
node ~/.claude/skills/design-taste-frontend/scripts/perf.mjs index.html --profile .taste-skill/chrome-check
```

`.taste-skill/` holds the checker's working files and is not committed.
