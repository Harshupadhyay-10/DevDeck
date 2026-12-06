# DevDeck website design

The site looks like the app: a dark navy panel lit by soft blue and violet
light, with frosted glass cards. It is dark only, like the deck itself.
Static HTML and CSS, system fonts, no JavaScript, no third-party requests.

## Color

| Token | Value | Role |
| --- | --- | --- |
| `--bg` | `#0B0E24` | Page background |
| `--bg-deep` | `#070919` | Footer, device bezels |
| `--glass` | `rgba(255,255,255,0.05)` | Card fill |
| `--glass-strong` | `rgba(255,255,255,0.09)` | Hovered card, nav |
| `--line` | `rgba(255,255,255,0.10)` | Card borders, dividers |
| `--text` | `#EEF0FA` | Body text and headings |
| `--muted` | `#A3A8C7` | Secondary text (7.9:1 on `--bg`) |
| `--faint` | `#7C82A6` | Captions and meta (4.9:1 on `--bg`) |
| `--blue` | `#4D97FF` | Primary buttons, links, focus |
| `--violet` | `#8E6CFF` | Second glow, eyebrows |
| `--on-blue` | `#0B0E24` | Text on primary buttons |

Button category colors come from the app: pink `#FF5E7E` media, indigo
`#7D7AFF` volume, orange `#FFA43A` Keep Awake and Build, teal `#4FD0DC`
Screenshot, green `#4CD97B` Terminal and Test, purple `#C17BFF` Git, grey
`#AEAEB2` Lock, red `#FF6B5E` Clean. They are used only for the small
dots and badges that stand for those buttons.

## Typography

System font stack (`-apple-system`, SF Pro on Apple devices). Mono:
`ui-monospace`, SF Mono.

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

Real screenshots only, from the iPhone simulator and the Mac app, never
mockups. Phones are shown landscape where the app is designed for it.
Icons on the page are small inline SVGs; SF Symbols are not used on the
web.
