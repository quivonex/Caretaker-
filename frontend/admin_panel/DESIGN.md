# CareTaker design (Material 3)

The app theme follows the CareTaker logo (`assets/images/logo_full.png`).

## Colours

| Role | Colour | Hex | Used for |
| --- | --- | --- | --- |
| Primary | Roof blue | `#0A5C9E` | Buttons, links, focus, selected states |
| Primary dark | "Care" navy | `#0D3B70` | Headings on tint, gradients, snackbars |
| Secondary | "Taker" teal | `#0A9EA5` / `#00767C` | Navigation indicator, chips, switches, info status |
| Tertiary / accent | Hand orange | `#F28C1A` / `#B35A00` | Badges, highlights, warning status |
| Background | | `#F3F7FB` | Page background |
| Text | | `#0F2440` / `#4D5F75` | Body / secondary text |

Gradients go navy → blue → teal, like the sweep of the logo.

## Where to change things

- `lib/utils/app_colors.dart` – every brand colour, gradient and status colour.
- `lib/utils/app_theme.dart` – full Material 3 `ColorScheme` and component themes
  (buttons, inputs, cards, chips, navigation, dialogs, date picker, menus...).
- `lib/widgets/common/brand_mark.dart` – `BrandMark` (logo symbol tile),
  `BrandBadge` (full logo) and `BrandWordmark` ("Care" navy + "Taker" teal).

## Typography

Poppins for headings (rounded, like the logo wordmark), Inter for body text,
both through `google_fonts`.

## App icons

Android, iOS, macOS, Windows and web icons were regenerated from the logo
symbol. App name: "CareTaker" (mobile) / "CareTaker Admin" (admin panel).

## After unzipping

```
flutter pub get
flutter analyze
flutter run
```
