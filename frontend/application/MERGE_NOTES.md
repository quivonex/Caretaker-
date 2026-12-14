# Merge notes

This project combines two copies of `caretaker_mobile`:

- **Caretaker design** – the copy with the redesigned caretaker screens.
- **Admin design** – the copy with the redesigned caretaker-admin screens.

## What came from where

| Part | Taken from |
| --- | --- |
| `lib/screens/caretaker/*` | Caretaker design |
| `lib/screens/caretaker_admin/*`, `lib/screens/shared/admin_dashboard.dart`, `profile_view.dart`, `care_request_resources.dart` | Admin design |
| `lib/screens/shared/attendance_resources.dart` | Caretaker design (check-in form style) |
| `lib/widgets/app_bars/page_header.dart`, `lib/widgets/buttons/primary_button.dart` | Caretaker design (adds to the original, nothing removed) |
| `lib/widgets/dialogs/dialogs.dart`, `lib/utils/app_colors.dart`, `assets/`, `pubspec.yaml` | Admin design (adds to the original, nothing removed) |

## Shared widgets that both designs changed

Both copies restyled the same shared widgets in different ways. Both versions
are kept, side by side:

- `xxx_caretaker.dart` – the caretaker design's version
- `xxx_admin.dart` – the admin design's version
- `xxx.dart` – a small switch that picks one at runtime

The switch is `useCaretakerDesign(context)` in
`lib/widgets/common/design_variant.dart`:

- signed in as **CARETAKER** → caretaker design
- **SUPER_ADMIN, CARETAKER_ADMIN, CUSTOMER** (and the login screens) → admin design

Widgets handled this way: `app_shell`, `bottom_bar`, `quick_access`,
`calendar_banner`, `dashboard_view`, `hero_card`, `identity_card`,
`stat_card`, `app_form`, `inbox_widgets`, `resource_page`.

Screens keep importing the same paths as before (for example
`widgets/cards/stat_card.dart`), so no screen code had to change.
`Stat` and `DashboardData` now live only in the switch files and are shared by
both versions.

## After unzipping

Generated folders (`build/`, `.dart_tool/`, `ephemeral/`) were removed. Run:

```
flutter pub get
flutter analyze
flutter run
```

## Second merge (12 Dec 2026)

Latest admin design + latest caretaker design combined again.

- Caretaker screens, `*_caretaker.dart` widgets, `availability_card.dart`,
  `service_banner.dart` and `care_requests_empty_screen.png` come from the caretaker design.
- Admin screens, `*_admin.dart` widgets, colors/theme, login/register screens come from the admin design.
- `resource_page.dart` is the switch again (admin performance page kept);
  the admin list page is in `resource_page_admin.dart`.
- `record_card_caretaker.dart` is the caretaker list card, used by `resource_page_caretaker.dart`.
- `page_header.dart`, `resource_detail.dart`, `documents_screen.dart`,
  `document_resources.dart`, `performance_resources.dart`: admin version kept,
  caretaker additions added and shown only for CARETAKER.

## Logic update (12 Dec 2026)

Added from the latest logic copy, design unchanged: Razorpay payments
(`razorpay_order.dart`, `razorpay_checkout.dart`, `payment_service.dart`,
`payment_resources.dart`), FCM push (`firebase_options.dart`, `push_service.dart`,
`main.dart`, `session_provider.dart`, `role_app.dart`, `notification_service.dart`,
`google-services.json`, AndroidManifest permission), new API endpoints/URLs,
`app_config.dart`, pubspec dependencies and generated plugin registrants.

## One theme for every role + logo (12 Dec 2026)

- `useCaretakerDesign()` now always returns false: caretaker, customer and admin
  all use the admin design (shell, bottom bar, lists, forms, dashboard).
- Caretaker routes use `screens/caretaker/caretaker_admin_theme_screens.dart`
  (same list screens as the customer/admin side). The old violet caretaker
  screens are still in the project but no longer opened.
- Leftover violet colours changed to the blue theme.
- CareTaker logo: `assets/images/logo.png`, used by `BrandMark` / `BrandBadge`
  (login, register, headers, drawer, role badge), a logo splash
  (`splash_gate.dart`, Android launch screen, web `index.html`) and the app
  icons (Android, iOS, macOS, web, Windows).
