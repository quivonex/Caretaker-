# OTP e-mail, phone notifications, AI assistant, customer details

## 1. OTP e-mails (why they were not sent)
The server `.env` had no SMTP settings, so Django used the *console* e-mail
backend: every OTP was only printed in the server terminal, never delivered.

Add to `caretaker_backend/.env` (Gmail example, see `.env.example`):

```
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USE_TLS=True
EMAIL_HOST_USER=yourname@gmail.com
EMAIL_HOST_PASSWORD=<16-letter App Password>
DEFAULT_FROM_EMAIL=Caretaker <yourname@gmail.com>
```

Gmail needs 2-Step Verification and an App Password
(https://myaccount.google.com/apppasswords); the normal Gmail password is refused.
Restart the server, then check:

```
python manage.py send_test_email you@example.com
```

It prints the settings and the exact SMTP error if sending fails. With
`DEBUG=True` the OTP APIs also return the SMTP reason in the error message.

## 2. Notifications in the phone notification bar
* Server: put the Firebase service account JSON at `caretaker_backend/firebase-service-account.json`
  (Firebase console > Project settings > Service accounts > Generate new private key).
  Pushes use the Android channel `caretaker_alerts` (high importance, heads-up).
* App: `flutter_local_notifications` shows pushes in the notification bar also while the
  app is open. If the server has no Firebase key, the app checks for new notifications
  every 30 s while it runs and shows them in the notification bar.
* Android 13+: the app asks for the notification permission after login; allow it.
* After pulling: `flutter pub get`, then rebuild the APK (`flutter clean` first if Gradle complains).

## 3. AI assistant
Floating robot button ("AI" badge) on every screen of the mobile app for customers,
caretakers and caretaker admins. Works without any key (built-in help in
`apps/ai_assistant/knowledge.py`, English / Marathi / Hindi keywords). Each answer can
include a button that opens the matching screen.

Optional, answers written by Claude:
```
pip install anthropic
AI_ASSISTANT_PROVIDER=anthropic
ANTHROPIC_API_KEY=sk-ant-...
AI_ASSISTANT_MODEL=claude-opus-5-5   # optional
```
Any LLM error falls back to the built-in answer.

APIs: `POST /api/ai-assistant/ask/ {message, session_id?}`, `POST /api/ai-assistant/welcome/`.

## 4. Customer details for admins
`POST /api/customers/admin/list/ {search?, is_active?}` lists every registered customer
(name, phone, e-mail, address, counts). `POST /api/customers/admin/detail/ {customer_id}`
returns addresses, patients, care requests, instrument requests, payments, complaints
and plans. The admin panel and the mobile app's admin Customers screen use them.
