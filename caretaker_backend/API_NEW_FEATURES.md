# API: request, center, instrument and payment features

All URLs start with `/api/`. Auth and response shape are unchanged
(`{"success": true, "data": ...}`). `GET` endpoints below also accept
`POST` with the same keys in the body unless noted.

## Money flow

```
customer --UPI (admin's QR)--> caretaker admin      Payment(paid_to = admin, method UPI)
caretaker admin --Razorpay--> super admin           Commission (X% of that payment)
caretaker admin --UPI (caretaker's QR)--> caretaker CaretakerPayout
```

Commission is created automatically when a customer payment to a
caretaker admin is confirmed (`SUCCESS`) **and** it is for a care center
booking, an instrument sale or an instrument rent. Home care is not
commissioned. Percentages are set by the super admin (default 2%).

Razorpay is no longer used for care requests or catalog instruments
(`/payments/razorpay/create-order/` answers 400 with a hint). It is still
used for subscriptions, old free-text instrument requests and commission.

---

## Patient  (`/patients/...`, existing endpoints)

New fields: `age` (int, optional), `doctor_name`, `doctor_phone`,
`doctor_hospital`, read-only `gender_label`.

* `date_of_birth` is now optional; one of `date_of_birth` / `age` is required.
* `gender` (`MALE` | `FEMALE` | `OTHER`) is required when creating.
* Reads always return `age` = current age (from date of birth when known).

## Care request  (`/care-requests/...`)

New writable fields on `create/` and `update/`:

| field | values |
|---|---|
| `care_basis` | `DAILY` (default) \| `WEEKLY` \| `MONTHLY` |
| `time_from`, `time_to` | `"HH:MM:SS"` daily duty hours |
| `care_location` | `HOME` (default) \| `CENTER` |
| `care_center` | center id, required when `CENTER` |
| `accommodation_by` | who gives the caretaker a place to stay: `CUSTOMER` \| `CARETAKER_ADMIN` \| `CARETAKER` |
| `meals_by` | who gives the caretaker food: same values |

New read-only fields: `care_basis_label`, `care_location_label`,
`care_center_name`, `patient_age`, `patient_gender`, `doctor_name`,
`doctor_phone`, `doctor_hospital`, `status_label`,
`payment_status` (`UNPAID` | `PENDING_VERIFICATION` | `PARTIALLY_PAID` | `PAID` | `NOT_DUE`)
and `payment` = `{payment_status, payment_status_label, amount_paid,
amount_pending_verification, amount_balance}`.

* `estimated_amount`: home = service price x days. Center = center
  `daily_rate` x days, or `monthly_rate` x months (30 days, rounded up)
  for `MONTHLY` bookings.
* A `CENTER` booking goes straight to that center's admin
  (`handled_by` is set); other admins get 409 on `admin-accept/`.
* Each `caretakers[]` item now has: `assignment_id`, `caretaker_id`,
  `caretaker_name`, `status`, `status_label`, `work_status`,
  `customer_decision` (`PENDING` | `ACCEPTED` | `REJECTED`),
  `customer_decision_label`, `customer_remarks`, and the caretaker card:
  `id, name, phone, photo, gender, age, experience_years, qualification,
  languages, skills, verification_status, is_addicted,
  has_police_certificate, avg_rating`.

### `POST /care-requests/customer-response/`  (customer)
`{request_id, caretaker_id (or assignment_id), decision: ACCEPT|REJECT, reason}`
* `reason` is required for `REJECT`.
* REJECT: assignment status becomes `CUSTOMER_REJECTED`, request goes back
  to `APPROVED` so the admin can send another caretaker. Allowed until the
  caretaker has reached the patient.
* Returns `data` (care request) and `assignment`.

## Assignment  (`/assignments/...`)

New read fields: `care_basis`, `time_from`, `time_to`, `care_location`,
`care_center_name`, `accommodation_by`, `meals_by`, `patient_age`,
`patient_gender`, `doctor_name`, `doctor_phone`, `contact_visible`,
`customer_decision`, `customer_decision_label`, `customer_decision_at`,
`customer_remarks`, `caretaker_profile` (card above; `null` for the
caretaker), `payout_status`. New status value `CUSTOMER_REJECTED`.

**Masked contact:** for a caretaker, until they accept the job
(`status` `ACCEPTED`/`COMPLETED`):
`customer_phone` = first 2 digits + stars (`98********`),
`customer_name` = first letter + `****`, `visit_address` = city and
pincode only, `contact_visible` = false. Admins and the customer always
get the full values.

`my-list/` (caretaker, GET or POST) filters: `status` (comma list),
`work_status`, `care_basis`, `care_location`, `date_from`, `date_to`,
`search`.

## Attendance (weekly / monthly bookings)

Daily check-in / check-out stay the same.

* `GET /attendance/by-assignment/?assignment_id=` (caretaker, customer,
  admin): one row per day from the start date to the end date or today:
  `{date, status PRESENT|ABSENT|HALF_DAY|LEAVE|NOT_MARKED, attendance_id,
  check_in_time, check_out_time, working_hours, remarks}` plus `summary`
  `{present, half_day, leave, absent}`. Past days with no check-in are `ABSENT`.
* `POST /attendance/mark-day/` (admin) `{assignment_id, date, status, remarks}`.

## Caretaker profile  (`/caretakers/...`)

New fields: `aadhaar_number` (12 digits, spaces allowed, unique),
`police_certificate` (file: pdf/jpg/png, 5 MB; non-criminal certificate),
`police_certificate_number`, `is_addicted` (bool, false = non addict),
`upi_qr` (image). Read-only: `age`, `gender_label`,
`verification_status_label`, `has_police_certificate`,
`addiction_status` (`ADDICT` | `NON_ADDICT`).

* `date_of_birth` must give an age of **18 to 45**.
* Aadhaar is masked (`XXXX XXXX 1234`) for anyone but admins and the
  caretaker; customers also get no bank details / certificate file.
* `GET|POST /caretakers/list/` filters: `search, gender, min_age, max_age,
  verification_status, is_addicted, has_police_certificate,
  min_experience, language, skill, state_id, district_id, taluka_id, village_id`.

## Care center  (`/centers/...`)  one record per caretaker admin

Fields: `id, owner, admin_name, admin_phone, has_center, name,
description, address, city, district, district_name, pincode, phone,
photo, capacity, facilities, daily_rate, monthly_rate, upi_id, upi_qr,
is_active`.

* `GET /centers/my/` (caretaker admin) -> record or `null`.
* `POST /centers/save/` (caretaker admin, multipart or JSON) creates or
  updates. `facilities` = list (JSON string allowed in multipart) of
  names or `{name, rate, unit}`. With `has_center=true`, `name` and a
  daily or monthly rate are required. With `has_center=false` the record
  just keeps the admin's UPI details.
* `GET /centers/list/` (anyone) active centers; filters `search, city,
  district_id, max_daily_rate`.
* `GET /centers/detail/?center_id=`.

The center's `upi_id` / `upi_qr` (else the admin profile's `upi_id`) is
where customers pay that admin.

## Instruments catalog  (`/equipment/items/...`)

Item fields: `id, owner, owner_name, name, description, image,
mode SELL|RENT|BOTH, mode_label, sell_price, rent_basis DAILY|MONTHLY,
rent_basis_label, rent_price, deposit, stock, in_stock, is_active`.

* `GET /equipment/items/list/?mode=SELL|RENT&search=&owner_id=&mine=true`
  (`BOTH` items appear for both modes; `mine=true` = admin's own, incl. hidden).
* `POST /equipment/items/create/` (admin), `update/` `{item_id, ...}`,
  `delete/` `{item_id}` (hides it).

Instrument request (`/equipment/create/`) now takes `item` (+
`request_type RENT|PURCHASE`, `quantity`, `duration_days`,
`required_from`). The server fills `equipment_name`, `rent_basis`,
`unit_price`, `total_amount` (sale: price x qty; rent: price x qty x days,
or x months for monthly items). Quantity is checked against `stock`.
Read adds: `item_name, item_image, seller_id, request_type_label,
status_label, amount, payment_status, payment`.
The item's owner (caretaker admin) can now approve / deliver its requests
via `update-status/`; admins' `all-list/` shows their items' requests.

## Customer pays the caretaker admin by UPI

* `GET /payments/payee/?care_request_id=` or `?equipment_request_id=`
  -> `{payee_id, payee_name, upi_id, upi_qr, amount, amount_due_now,
  upi_link, payment_status, payment_status_label, amount_paid,
  amount_pending_verification, amount_balance, note}`.
  Show `upi_qr` if present, else render `upi_link` as a QR code.
  Care: after an admin accepts the request. Instruments: after approval.
* `POST /payments/upi/submit/` (multipart) `{care_request | equipment_request
  (or *_id), amount (optional, default = due now; part payments allowed),
  utr_number, screenshot (optional), notes}` -> Payment `UPI`, `PENDING`.
* Admin confirms with the existing `POST /payments/verify/ {payment_id,
  status SUCCESS|FAILED}`; `verification_reference` defaults to the UTR.
  A caretaker admin can only confirm payments made to them.
* `GET /payments/received/?status=` (admin): payments made to me.

Payment read adds: `status_label, paid_to, paid_to_name, utr_number,
payment_screenshot, commission {id, percent, amount, status, status_label}`.

## Commission (super admin)

* `GET /payments/commission/settings/` -> `{care_commission_percent,
  equipment_sell_commission_percent, equipment_rent_commission_percent,
  updated_by_email, updated_at}`.
* `POST /payments/commission/settings/update/` (super admin) any of the 3
  percents (0 to 100). Applies to payments confirmed afterwards.
* `GET /payments/commission/due/?status=&source=` (caretaker admin) and
  `GET /payments/commission/all/?status=&source=&payer_id=` (super admin)
  -> `summary {due_amount, paid_amount, due_count, paid_count}` and rows
  `{id, payer, payer_name, payer_email, source CARE|EQUIPMENT_SELL|EQUIPMENT_RENT,
  source_label, reference, payment, care_request, equipment_request,
  customer_name, base_amount, percent, amount, status DUE|PAID|WAIVED,
  status_label, gateway_order_id, gateway_payment_id, paid_at, created_at}`.
* `POST /payments/commission/razorpay/create-order/ {commission_ids: []}`
  (caretaker admin; empty = all due) -> Razorpay Checkout data
  `{commission_ids, key_id, order_id, amount (paise), currency, name,
  description, prefill}`.
* `POST /payments/commission/razorpay/verify/ {razorpay_order_id,
  razorpay_payment_id, razorpay_signature}` -> rows marked `PAID`.
  The Razorpay webhook also marks them paid.
* `POST /payments/commission/mark/ {commission_id, status PAID|WAIVED|DUE,
  reference}` (super admin, for money received outside Razorpay).

## Caretaker admin pays the caretaker (UPI)

Payout read adds `caretaker_upi_qr` (image URL) and `status_label`
(`caretaker_upi_id`, `upi_link` already existed). Admin marks paid with
`POST /caretakers/payouts/update/ {payout_id, status PAID,
payment_method UPI, payment_reference (UTR)}`.
