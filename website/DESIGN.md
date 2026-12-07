# DevDeck website design

A developer-product page: dark, dense and interactive. The page shows the
product working instead of describing it. Static HTML, one stylesheet
(`assets/site.css`) and one script (`assets/site.js`), shared by every page.
No video, no third-party requests: Geist is self-hosted in `assets/fonts`.

## Background

A fixed layer behind the page (`.bg`): three large blurred colour fields
(blue, indigo, teal) that drift slowly, and a light noise texture. Cards are translucent so the colour
shows through.

## Colour

| Token | Value | Role |
| --- | --- | --- |
| `--bg` | `#05070f` | Page ground under the background layer |
| `--ink` | `#eef1f8` | Headings and body text |
| `--ink-2` | `#b7bfd3` | Secondary text |
| `--ink-3` | `#8790a8` | Labels and meta only |
| `--blue`, `--blue-2` | `#3b8cff`, `#7ab4ff` | Accent: eyebrows, links, highlights |
| `--line`, `--line-2` | white at 8% and 14% | Borders |
| `--pink`, `--indigo`, `--orange`, `--purple`, `--green`, `--cyan`, `--red` | | The app's button colours, used only on deck tiles and status |

The primary button is near-white on the dark ground. No gradient text.

## Type

Geist 400 to 700 for everything, tight negative tracking on headings;
Geist Mono for eyebrows, tags, code and the terminal. Headings scale with
`clamp()`: `.h1` 42 to 92px, `.h2` 32 to 56px, `.h3` 21px.

## Shape

Radius 10, 16, 24 and 32px. Cards are 24px with a 1px border and a cursor
spotlight on hover. Shadows are neutral black, never coloured glows. No
kicker labels above section headings.

## Interactive parts

- Hero: typed command, and a live demo. Tapping a tile on the drawn phone
  sends an `{ "action": id }` packet along the wire and the Mac terminal
  types and runs the command. It plays itself until the visitor taps.
  Clean asks for confirmation, like the app.
- Mac app screenshot with numbered hotspots linked to a legend.
- Kiosk: a live clock in the visitor's time and Home light switches.
- Privacy statement whose words light up as you scroll.
- Permission switches that show what stops working when one is off.
- Count-up stats, a tool marquee, scroll progress bar, reveal on scroll.

All motion stops under `prefers-reduced-motion`.

## Photos

Only real screenshots in `assets/shots`: deck landscape and portrait, kiosk
landscape and portrait, and the Mac app. Tool logos in `assets/icons`.

## Checking

Serve `website/` locally and load it at 320, 390, 820 and 1440 wide. Nothing
may be wider than the viewport.
