# Dummy data for testing

PowerShell, in `caretaker_backend` with the venv active:

```powershell
python manage.py seed_dummy_data            # create
python manage.py seed_dummy_data --reset    # delete the dummy data and create it again
python manage.py seed_dummy_data --delete   # remove the dummy data
python manage.py test apps.accounts         # 4 tests for the seed
```

Run `python manage.py import_locations` first so the users get real
state / district / taluka / village links (it still works without).

Every password: **Dummy@123**. Log in with the e-mail.

| Role | Login | Name | District |
|---|---|---|---|
| SUPER_ADMIN | superadmin@example.com | Super Admin | - |
| CARETAKER_ADMIN | cadmin1@example.com | Rahul Deshmukh | Pune |
| CARETAKER_ADMIN | cadmin2@example.com | Sneha Kulkarni | Mumbai |
| CARETAKER_ADMIN | cadmin3@example.com | Amit Patil | Nashik |
| CARETAKER_ADMIN | cadmin4@example.com | Pooja Joshi | Nagpur |
| CARETAKER_ADMIN | cadmin5@example.com | Vikas Shinde | Satara |
| CARETAKER | caretaker1@example.com | Sunita Pawar | Pune |
| CARETAKER | caretaker2@example.com | Ganesh More | Mumbai |
| CARETAKER | caretaker3@example.com | Kavita Jadhav | Nashik |
| CARETAKER | caretaker4@example.com | Sachin Gaikwad | Nagpur |
| CARETAKER | caretaker5@example.com | Anita Chavan | Satara |
| CUSTOMER | customer1@example.com | Prakash Bhosale | Pune |
| CUSTOMER | customer2@example.com | Meena Sawant | Mumbai |
| CUSTOMER | customer3@example.com | Suresh Kale | Nashik |
| CUSTOMER | customer4@example.com | Asha Naik | Nagpur |
| CUSTOMER | customer5@example.com | Dilip Mane | Satara |

## What each role gets

- **Caretaker admin N**: admin profile (ADM-DEMO-0N), region = their district.
- **Caretaker N**: registered by caretaker admin N, verified profile with
  location, bank and UPI details, availability Monday-Saturday 9 AM-6 PM.
- **Customer N**: home address in the same district, 2 patients, and
  3 care requests handled by caretaker N:
  1. Completed: 2 days of attendance, payment (+ automatic invoice),
     rating, caretaker payout (paid for caretakers 1, 3, 5; pending for 2, 4)
  2. In progress: accepted, attended yesterday, checked in today
  3. Pending: waiting for an admin to assign
- Customers 1 and 2 have an active subscription; customers 1 and 3 have a
  complaint (open / resolved).
- 3 service categories with 6 services and 2 subscription plans are
  added if they don't exist (kept by --delete).
- Notifications are created by the app itself.

Only these 16 users and their records are deleted by --reset / --delete.
