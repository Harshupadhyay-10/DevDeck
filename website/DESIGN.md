# DevDeck website design

The site should feel like the app: a calm, native Apple developer tool.
Built from the app's own brand (the two-key DeckMark, its blue and
violet, and the navy of the launch screen), not from other sites.
Values live as CSS variables in `assets/site.css`; pages use the names.

## Color

| Token | Light | Dark | Role |
| --- | --- | --- | --- |
| `--bg` | #FFFFFF | #0D1029 | Page background |
| `--surface` | #F5F6FA | #161B45 | Cards, code, the deck mockup frame |
| `--border` | #E3E5EE | #2A3060 | Dividers and card edges |
| `--text` | #11142B | #EEF0FA | Body and headings |
| `--muted` | #5A5F7A | #A3A8C7 | Secondary text (6.3:1 and 8.0:1) |
| `--primary` | #1F6FE5 | #4D97FF | Primary button fill |
| `--on-primary` | #FFFFFF | #0D1029 | Text on the primary button (4.7:1 and 6.4:1) |
| `--link` | #1A64D6 | #6FA9FF | Links and focus rings |
| `--brand-blue` | #2F86FF | #2F86FF | Front key of the mark, deck tiles. Never text on white |
| `--brand-violet` | #8E6CFF | #8E6CFF | Back key of the mark only |
| `--danger` | #D93025 | #FF6B5E | The Clean tile, warnings |

The hero band is always navy (#161B45 to #0D1029), as on the app's launch
screen, in both themes. No other gradients.

## Typography

System fonts only, so the site makes no font requests:
`-apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif`,
and `ui-monospace, "SF Mono", Menlo, monospace` for commands.

| Step | Size / line height | Weight | Use |
| --- | --- | --- | --- |
| display | clamp(40px, 6vw, 64px) / 1.05 | 700 | Hero title |
| h2 | clamp(28px, 4vw, 40px) / 1.15 | 700 | Section titles |
| h3 | 20px / 1.3 | 600 | Feature and step titles |
| lead | 20px / 1.5 | 400 | Hero and section intros |
| body | 17px / 1.6 | 400 | Running text, max 68ch |
| small | 15px / 1.5 | 400 | Captions, footer, requirements |
| mono | 15px / 1.5 | 500 | Commands |

## Spacing

8px scale: 4, 8, 12, 16, 24, 32, 48, 64, 96. Sections are 96px apart
(64px on phones). Content width 1080px, text columns 68ch, 24px page
gutter (16px on phones).

## Shape and depth

Radius: 8 (inputs, code), 16 (cards), 26% of size for key tiles, like
the mark. One shadow, `--shadow`, for the deck mockup only. Cards use a
border, not a shadow.

## Components

- **Primary button**: `--primary` fill, `--on-primary` text, 12px by
  20px padding, radius 12. Hover darkens 8%. Focus: 3px `--link`
  outline offset 3px.
- **Secondary button**: transparent, 1px `--border`, `--text`.
- **Link**: `--link`, underlined on hover and always in running text.
- **Card**: `--surface`, 1px `--border`, radius 16, 24px padding.
- **Nav**: mark and name on the left, three text links on the right.
- **Footer**: small text, links to privacy, support, GitHub.

## Imagery and icons

No stock photos and no screenshots until real ones exist. The product
is shown with an HTML/CSS mockup of the real deck (the six default
buttons). Icons are simple inline SVG strokes, 1.75px, drawn for this
site. SF Symbols are not used on the web, since their license limits
them to Apple platform apps.

Avoid: glass effects on the web page, gradient text, emoji, three
identical cards in a row, centering every section.
