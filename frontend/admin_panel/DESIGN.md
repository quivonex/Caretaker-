# CareTaker design (Material 3)

The theme is "Fresh Teal Healthcare" (design 2 of the theme showcase),
shared with the mobile app in `frontend/application`.

## Colours

| Role | Hex | Used for |
| --- | --- | --- |
| Primary (fresh teal) | `#009C95` | Buttons, links, focus, selected states, hero banner |
| Primary dark / light | `#00736E` / `#2BBFB7` | Gradients, pressed states |
| Deep teal | `#0B4F4B` | Headings on tint, sidebar (`#073B38`) |
| Tonal | `#DDF3F1` / `#C4E8E5` | Chips, action tiles, selected rows |
| Accent (orange) | `#F28C1A` | Badges, highlights, warning status |
| Background | `#F0FAF8` | Page background |
| Text | `#1B2B2A` / `#52625F` | Body / secondary text |

To switch to another showcase theme (for example "Sky Blue Material 3",
primary `#1976D2`, background `#F1F7FF`), change the brand values at the
top of `lib/utils/app_colors.dart` in both apps.

## Where to change things

- `lib/utils/app_colors.dart` – every brand colour, gradient and status colour.
- `lib/utils/app_theme.dart` – full Material 3 `ColorScheme` and component themes
  (buttons, inputs, cards, chips, navigation, dialogs, date picker, menus...).
- `lib/widgets/common/brand_mark.dart` – `BrandMark` (logo symbol tile),
  `BrandBadge` (full logo) and `BrandWordmark` ("Care" navy + "Taker" teal).

## Typography

Inter (through `google_fonts`), the same simple font as the mobile app.
Buttons are pill shaped and cards are flat with a thin border.

## Dashboard and notifications

- `lib/widgets/cards/dashboard_blocks.dart` – `KpiStrip`, `PipelineCard`
  (care requests by stage), `AttentionPanel` (work waiting for the admin),
  `MoneyPanel` and `MeterCard`, used by the Super Admin dashboard.
- `lib/screens/notifications/notifications_screen.dart` – unread summary,
  filter pills and a list grouped by day.

## App icons

Android, iOS, macOS, Windows and web icons were regenerated from the logo
symbol. App name: "CareTaker" (mobile) / "CareTaker Admin" (admin panel).

## After unzipping

```
flutter pub get
flutter analyze
flutter run
```
