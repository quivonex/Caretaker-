# Caretaker ERP - Super Admin Panel (Flutter Web)

Fakt SUPER_ADMIN sathi. Django backend badalaycha nahi (khali `ALLOWED_HOSTS` bagha).

**Note:** ha redesign Dart/Flutter compiler var compile kiva run kelela nahi.

## Run
    flutter pub get
    flutter run -d chrome --web-port=5000 --dart-define=BASE_URL=http://127.0.0.1:8000

Backend dusrya IP var asel (udaharan `192.168.31.93`): `config/settings.py` chya `ALLOWED_HOSTS` madhe to IP add kara, `python manage.py runserver 0.0.0.0:8000` chalva ani `BASE_URL=http://192.168.31.93:8000` dya.

Login: `python manage.py createsuperuser` ne banavlela user.

## Layout
- Dark sidebar: gat ughadta/band karta yetat. Menu button ne lahan/motha hoto.
- Top bar: breadcrumbs, "Go to page" search, notifications, account menu.
- Dashboard: summary cards, 6 mahinyacha payment chart, pending actions, status charts, recent records.
- Lists: status tabs, search, filters, column sorting, row actions, pagination.
- Record details: ujvya bajula panel. Forms: popup (mothe forms 2 columns).

Colours: `lib/utils/app_colors.dart`
