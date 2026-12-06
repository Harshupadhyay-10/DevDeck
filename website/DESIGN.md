# DevDeck website design

The site looks like the app: the deck's navy backdrop lit by blue and
violet, glass tiles with 28px corners, and SF Rounded for display type,
as in the app's clock and buttons. It is dark only, like the deck itself.
Pages read as numbered chapters (01 Your own scripts, 02 Kiosk mode...),
with the text in a narrow left column lined up with a large real
screenshot on the right. The page is signed "DevDeck by Harsh Upadhyay"
in the hero and the footer.
Static HTML and CSS, system fonts, no JavaScript, no third-party requests.

## Color

| Token | Value | Role |
| --- | --- | --- |
| `--navy` | `#0D1029` | Page background, the app's backdrop base |
| `--midnight` | `#161B45` | Top of backdrop sections |
| `--deep` | `#080A1C` | Footer, script card |
| `--tile` | `rgba(255,255,255,0.06)` | Glass tile and card fill |
| `--tile-strong` | `rgba(255,255,255,0.10)` | Secondary buttons, tags |
| `--line` | `rgba(255,255,255,0.10)` | Borders and dividers |
| `--text` | `#F2F3FA` | Headings and body |
| `--muted` | `#A3A8C7` | Secondary text |
| `--faint` | `#7C82A6` | Captions and meta |
| `--blue` | `#2F86FF` | Primary buttons (the app's DeckMark blue) |
| `--blue-text` | `#6FA9FF` | Links, chapter numbers, focus rings |
| `--violet` | `#8E6CFF` | Backdrop light |

Backdrop sections (hero, the drawn deck, downloads) layer the app's light:
violet at the top right, blue at the left and bottom right, fading into
the navy page at their edges so they have no hard lines.

Button category colors come from the app: pink `#FF5E7E` media, indigo
`#7D7AFF` volume, orange `#FFA43A` Keep Awake and Build, teal `#4FD0DC`
Screenshot, green `#4CD97B` Terminal and Test, purple `#C17BFF` Git, grey
`#AEAEB2` Lock, red `#FF6B5E` Clean. They are used only for the small
dots and badges that stand for those buttons.

## Typography

Display: `ui-rounded` (SF Pro Rounded on Apple devices) for headings,
tile labels and the signature. Body: the system font stack (SF Pro).
Mono: `ui-monospace`, SF Mono.

| Role | Size | Weight |
| --- | --- | --- |
| Hero title | clamp(44px, 7vw, 84px) | 700, -0.03em |
| Section title | clamp(32px, 4.5vw, 52px) | 700, -0.02em |
| Card title | 20px | 600 |
| Lead | 20px / 1.5 | 400 |
| Body | 17px / 1.6 | 400 |
| Caption, eyebrow | 14px | 600, eyebrow uppercase +0.08em |

## Spacing and shape

8px scale: 4, 8, 12, 16, 24, 32, 48, 64, 96, 128. Content width 1120px,
gutters 24px (16px on phones). Sections 128px apart on desktop, 80px on
phones. Radius: 12px small, 20px cards, 28px large cards, device frames
scale with width. One shadow for floating devices.

## Components

- Buttons: primary is solid blue with navy text; secondary is glass
  with a light border. Both 52px tall, pill shaped, with visible focus.
- Cards: glass fill, 1px line border, 20 to 28px radius.
- Device frames: real screenshots inside a near-black bezel with a large
  radius, landscape phones for the deck and kiosk, a window for the Mac.
- Nav: sticky, frosted, with the Download button on the right.

## Imagery

Real screenshots and a real screen recording only, from the iPhone
simulator and the Mac app, never mockups. The hero video is recorded with
`scripts/record-demo.sh` and plays muted and looped, with a poster frame.
Phones are shown landscape where the app is designed for it.
Icons on the page are small inline SVGs; SF Symbols are not used on the
web.
