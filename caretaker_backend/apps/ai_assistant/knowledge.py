# ==========================================================
# Caretaker app help assistant - built-in knowledge base.
#
# Works without any paid API key: the user's question is matched
# against topics for their role (customer / caretaker / admin) and
# the matching step-by-step answer is returned, together with an
# "action" (a screen of the mobile app to open) and follow-up
# suggestions shown as chips in the chat.
#
# Keywords include English, Marathi and Hindi words (Devanagari and
# the way people type them in English letters).
# ==========================================================
import re

CUSTOMER = "CUSTOMER"
CARETAKER = "CARETAKER"
ADMIN = "ADMIN"  # SUPER_ADMIN and CARETAKER_ADMIN


def role_group(role):
    if role in ("SUPER_ADMIN", "CARETAKER_ADMIN"):
        return ADMIN
    if role == "CARETAKER":
        return CARETAKER
    return CUSTOMER


def T(id, roles, keywords, answer, route=None, route_label=None, suggestions=()):
    return {
        "id": id, "roles": set(roles), "keywords": keywords,
        # Join wrapped lines ("\n   text") so the chat bubble wraps them itself.
        "answer": re.sub(r"\n[ \t]{2,}", " ", answer.strip()),
        "route": route, "route_label": route_label, "suggestions": list(suggestions),
    }


ALL = (CUSTOMER, CARETAKER, ADMIN)

TOPICS = [
    # ---------------- common ----------------
    T("greeting", ALL,
      ["hello", "hi", "hey", "namaskar", "namaste", "नमस्कार", "नमस्ते", "help me", "madat",
       "मदत", "good morning"],
      "Hello! I am the Caretaker assistant. Ask me how to do anything in this app, "
      "for example how to book a caretaker, request an instrument or raise a complaint.",
      suggestions=["How do I book a caretaker?", "How to request an instrument?",
                   "How to raise a complaint?"]),

    T("notifications", ALL,
      ["notification", "notifications", "alert", "suchana", "सूचना", "bell", "notify",
       "message aala nahi", "not getting notification"],
      """
Notifications:
1. Tap the bell icon on the top bar (or Menu > Notifications) to see all messages.
2. Tap a notification to mark it read; use "Mark all read" to clear the badge.
3. To get them in the phone's notification bar, allow "Notifications" when the app asks
   (Android: Settings > Apps > CareTaker > Notifications > Allow).
New request, assignment, payment and complaint updates are sent automatically.
""", route="/notifications", route_label="Open notifications"),

    T("profile", ALL,
      ["profile", "my account", "change name", "edit profile", "phone number change",
       "profile update", "mahiti badal", "प्रोफाइल"],
      """
Your profile:
1. Tap "Profile" in the bottom bar.
2. Tap Edit to change your name, phone number and photo, then Save.
3. "Change password" is on the same page. Use "Logout" at the bottom to sign out.
""", route="/profile", route_label="Open profile"),

    T("password", ALL,
      ["password", "forgot", "reset password", "otp", "login otp", "pasword", "पासवर्ड",
       "visarlo", "विसरलो", "login nahi", "cannot login", "otp not received"],
      """
Login and password help:
- Forgot password: on the login page tap "Forgot password", enter your e-mail, enter the
  6-digit OTP mailed to you and set a new password.
- Login with OTP: tap "Login with OTP on email", enter your e-mail, tap Send OTP, then
  enter the OTP and tap "Verify & login".
- OTP is valid for 5 minutes. Check the Spam / Promotions folder if it is not in the inbox.
"""),

    T("documents", ALL,
      ["document", "upload", "aadhar", "aadhaar", "certificate", "kagadpatra", "कागदपत्र",
       "id proof", "file upload"],
      """
Documents:
1. Open Profile > Documents.
2. Tap + / Upload, choose the document type (ID proof, certificate, report...) and pick
   the file or take a photo.
3. The admin verifies it; the status changes to Verified or Rejected with a reason.
""", route="/documents", route_label="Open documents"),

    # ---------------- customer ----------------
    T("care_request", (CUSTOMER,),
      ["care request", "book", "booking", "request form", "form", "caretaker pahije",
       "caretaker hava", "caretaker chahiye", "need caretaker", "बुकिंग", "nurse", "नर्स",
       "attendant", "request kasa", "form kasa", "bharane", "bharava", "भरणे", "fill",
       "new request", "service request"],
      """
How to fill the care request form:
1. First add the patient: Menu > Patients > + (name, age or date of birth, gender,
   relationship, address, doctor details).
2. Open "Requests" in the bottom bar and tap + (New request).
3. Choose the Patient and the Service.
4. "Caretaker needed on": Daily, or a longer basis.
5. "Where will the patient stay?": At home, or at a Caretaker center (then choose the center).
6. Pick the Start date, Time from / Time to and the Number of days.
7. Say who gives the caretaker food (jevan) and stay (rahane).
8. Write the disease / medical condition, injury details and any special requirements.
9. Tap Submit. The admin reviews it, approves it with an amount and assigns a caretaker.
   You get a notification at each step and can Pay from the request once it is approved.
""", route="/care-requests", route_label="Open care requests",
      suggestions=["How do I add a patient?", "How do I pay?", "How to cancel a request?"]),

    T("patient", (CUSTOMER,),
      ["patient", "add patient", "rugna", "रुग्ण", "मरीज", "mareez", "family member"],
      """
Add a patient:
1. Menu > Patients > + (New patient).
2. Fill name, age or date of birth, gender, relationship (father, mother...), blood group,
   medical condition, allergies, doctor name / phone and the address.
3. Save. The patient now appears in the care request and instrument request forms.
""", route="/patients", route_label="Open patients"),

    T("cancel_request", (CUSTOMER,),
      ["cancel", "radd", "रद्द", "cancel request", "edit request", "change request"],
      """
Edit or cancel a care request:
1. Open Requests and tap the request.
2. While it is still Pending you can tap Edit to change details, or "Cancel request".
3. After it is approved, contact support through Complaints if you need changes.
""", route="/care-requests", route_label="Open care requests"),

    T("equipment", (CUSTOMER,),
      ["instrument", "instruments", "equipment", "machine", "oxygen", "wheelchair", "bed",
       "walker", "rent", "buy", "bhade", "भाडे", "vikat", "विकत", "upkaran", "उपकरण",
       "medical equipment", "kiraya"],
      """
How to request an instrument (buy or rent):
1. Menu > Instruments (buy / rent).
2. In "Buy / Rent" you see the price list. Tap an instrument (oxygen concentrator,
   wheelchair, hospital bed...).
3. Choose Buy or Rent, the quantity, the patient, the delivery address, the date you need
   it from and, for rent, the number of days.
4. Tap Submit. The admin confirms the price, then you can pay from "My requests".
5. Track it in the "My requests" tab: Pending > Approved > Delivered > Returned (for rent).
""", route="/equipment", route_label="Open instruments",
      suggestions=["How do I pay?", "How to raise a complaint?"]),

    T("payment", (CUSTOMER,),
      ["pay", "payment", "paise", "पैसे", "पेमेंट", "upi", "razorpay", "online payment",
       "bharna", "fees", "amount", "kiti", "किती", "price", "rate"],
      """
Payments:
1. When the admin approves a request with an amount, open the request and tap "Pay".
2. Pay online (Razorpay: UPI, card, net banking) or pay by UPI and enter the UTR number /
   screenshot so the admin can confirm it.
3. See all payments in the "Payments" tab; the invoice is created automatically after a
   successful payment (Menu > Invoices).
""", route="/payments", route_label="Open payments"),

    T("invoice", (CUSTOMER,),
      ["invoice", "bill", "receipt", "pavati", "पावती", "बिल"],
      """
Invoices: Menu > Invoices. Each successful payment creates an invoice; tap it to view or
download the PDF.
""", route="/invoices", route_label="Open invoices"),

    T("subscription", (CUSTOMER,),
      ["subscription", "plan", "plans", "package", "monthly plan", "yojana"],
      """
Plans: open the "Plans" tab, compare the plans (duration, price, features), tap
Subscribe and pay. Active and past plans are listed on the same page.
""", route="/subscriptions", route_label="Open plans"),

    T("complaint", (CUSTOMER, CARETAKER, ADMIN),
      ["complaint", "complaints", "takrar", "तक्रार", "शिकायत", "shikayat",
       "problem", "issue", "samasya", "समस्या", "help desk", "support"],
      """
How to raise a complaint / get help:
1. Menu > Complaints > + (New complaint).
2. Choose the category (service quality, caretaker behaviour, late service, payment,
   safety, instrument, salary / payout, other) and, if it is about a visit or an
   instrument, choose it.
3. Write a short subject and the full description, then Submit.
4. The admin team is notified; the status moves Open > Assigned > In progress > Resolved and you can
   read the resolution notes on the complaint.
""", route="/complaints", route_label="Open complaints"),

    T("rating", (CUSTOMER,),
      ["rate", "rating", "review", "feedback", "star", "abhipray", "अभिप्राय"],
      """
Rate your caretaker: Menu > Rate Caretaker > +, choose the caretaker visit, give 1-5 stars
and a short review, then Submit.
""", route="/ratings", route_label="Open ratings"),

    T("centers", (CUSTOMER,),
      ["center", "centre", "care center", "kendra", "केंद्र", "hostel", "stay at center"],
      """
Care centers: Menu > Care Centers shows nearby centers with facilities and rates. To book
one, make a care request and choose "At a Caretaker center" in "Where will the patient stay?".
""", route="/centers", route_label="Open care centers"),

    T("track", (CUSTOMER,),
      ["status", "track", "where is caretaker", "caretaker kuthe", "assigned", "kon yenar",
       "who is coming", "caretaker details"],
      """
Track your request: open Requests and tap it. The status shows Pending, Approved,
Assigned, In progress or Completed. When a caretaker is assigned you see their name and
can follow the visit (on the way, reached, started, completed) there.
""", route="/care-requests", route_label="Open care requests"),

    # ---------------- caretaker ----------------
    T("accept_job", (CARETAKER,),
      ["accept", "accept request", "new job", "job", "jobs", "request accept", "swikar",
       "स्वीकार", "reject", "nakar", "नकार", "assignment", "kam", "काम", "duty"],
      """
How to accept a request (job):
1. Open "My Jobs" in the bottom bar. New requests from the admin are in the "New" tab.
2. Tap the job to see the patient, address, care basis, time, days and who gives food / stay.
3. Tap "Accept" and confirm. It moves to the "Accepted" tab.
   (If another caretaker accepted first you see "Accepted by another caretaker".)
4. To refuse, tap "Reject request" and write the reason.
5. Completed jobs are in the "Completed" tab.
""", route="/assignments", route_label="Open my jobs",
      suggestions=["How do I start the service?", "How to mark attendance?"]),

    T("start_service", (CARETAKER,),
      ["start service", "start", "suru", "सुरु", "work status", "on the way", "reached",
       "finish", "complete", "complete service", "service tracking", "end service"],
      """
Start and finish the service:
1. Check in for today first (Attendance > Check In).
2. Home > Start service, choose the job.
3. Update work status as you go: On the way > Reached patient > Started.
4. When done, tap "Finish service" / "Complete service", write what was done (notes) and
   save. "Work completed" closes the job and the admin and customer are notified.
""", route="/service-tracking", route_label="Open service tracking"),

    T("attendance", (CARETAKER,),
      ["attendance", "check in", "checkin", "check out", "checkout", "hajeri", "हजेरी",
       "upasthiti", "present", "absent", "leave", "suttee", "सुट्टी"],
      """
Mark attendance:
1. Open "Attendance" in the bottom bar.
2. Tap "Check In": allow location (GPS) and take the live photo. Mock / fake GPS is refused.
3. At the end of the day tap "Check Out" the same way.
4. The monthly overview shows Present, Half day, Absent and Leave days.
""", route="/attendance", route_label="Open attendance"),

    T("availability", (CARETAKER,),
      ["availability", "available", "slot", "time slot", "work hours", "weekly off",
       "vel", "वेळ", "free time"],
      """
Set your availability: Menu > Availability > Add Slot, choose the day, time from / to and
save. Mark Weekly off or Unavailable days so the admin assigns jobs only when you are free.
""", route="/availability", route_label="Open availability"),

    T("payout", (CARETAKER,),
      ["payout", "salary", "pagar", "पगार", "my payments", "earning", "kamai", "upi id",
       "bank", "money", "paise kadhi"],
      """
Your payments (payouts):
1. Open "Payments" in the bottom bar (My Payments).
2. Each completed job adds your share; you see Pending and Paid amounts.
3. Add your UPI id / bank account in Profile so the admin can pay you.
4. When the admin pays you, the payout turns Paid with the reference number.
""", route="/payouts", route_label="Open my payments"),

    T("caretaker_ratings", (CARETAKER,),
      ["rating", "ratings", "review", "performance", "star", "score"],
      """
Menu > My Ratings shows customer stars and reviews. Menu > Performance shows your
completed jobs, attendance and average rating for the month.
""", route="/ratings", route_label="Open my ratings"),

    # ---------------- admin ----------------
    T("admin_requests", (ADMIN,),
      ["care request", "approve", "assign", "assign caretaker", "request", "reject request"],
      """
Handle a care request: open Care requests, tap one, "Mark reviewing", then "Approve &
set amount" (or Reject with a reason). Next tap "Assign caretaker", choose a free
caretaker and save. The customer and caretaker are notified.
""", route="/care-requests", route_label="Open care requests"),

    T("admin_customers", (ADMIN,),
      ["customer", "customers", "grahak", "ग्राहक", "customer details", "customer list"],
      """
Customers: open Customers to see every registered customer with name, phone, e-mail,
address and counts. Tap one to see their patients, addresses, care requests, instrument
requests, payments, complaints and plans.
""", route="/customers", route_label="Open customers"),
]

FALLBACK = {
    CUSTOMER: ("I can help you use the Caretaker app: booking a caretaker (care request "
               "form), adding patients, requesting instruments, payments and invoices, "
               "plans, complaints / help and ratings. What would you like to do?"),
    CARETAKER: ("I can help you with your caretaker work in the app: accepting jobs, "
                "starting and finishing a service, attendance check-in / check-out, "
                "availability, your payments, ratings and complaints. What do you need?"),
    ADMIN: ("I can help with care requests, assigning caretakers, customers, payments, "
            "complaints and notifications. What would you like to do?"),
}

DEFAULT_SUGGESTIONS = {
    CUSTOMER: ["How do I book a caretaker?", "How to request an instrument?",
               "How to raise a complaint?", "How do I pay?"],
    CARETAKER: ["How do I accept a request?", "How to mark attendance?",
                "How do I start the service?", "When do I get paid?"],
    ADMIN: ["How do I assign a caretaker?", "Where are customer details?"],
}


def _normalize(text):
    return re.sub(r"\s+", " ", str(text or "").lower()).strip()


def _score(text, words, topic):
    score = 0
    for kw in topic["keywords"]:
        kw = kw.lower()
        if " " in kw or not kw.isascii():
            if kw in text:
                score += 3 if " " in kw else 2
        elif kw in words or (len(kw) > 4 and any(w.startswith(kw) for w in words)):
            score += 2
    return score


def find_topic(message, role):
    group = role_group(role)
    text = _normalize(message)
    words = set(re.findall(r"[a-z]+", text))
    best, best_score = None, 0
    for topic in TOPICS:
        if group not in topic["roles"]:
            continue
        s = _score(text, words, topic)
        if s > best_score:
            best, best_score = topic, s
    return best


def topics_for(role):
    group = role_group(role)
    return [t for t in TOPICS if group in t["roles"]]


def answer(message, role):
    """Rule based answer: {reply, action, suggestions, topic}."""
    group = role_group(role)
    topic = find_topic(message, role)
    if not topic:
        return {"reply": FALLBACK[group], "action": None,
                "suggestions": DEFAULT_SUGGESTIONS[group], "topic": None}
    action = None
    if topic["route"]:
        action = {"route": topic["route"], "label": topic["route_label"] or "Open"}
    return {
        "reply": topic["answer"], "action": action,
        "suggestions": topic["suggestions"] or [
            s for s in DEFAULT_SUGGESTIONS[group]
            if (find_topic(s, role) or {}).get("id") != topic["id"]][:3],
        "topic": topic["id"],
    }


def knowledge_text(role):
    """All help topics of a role, used as context for the optional LLM."""
    return "\n\n".join(
        f"## {t['id']}" + (f" (app screen: {t['route']})" if t["route"] else "")
        + f"\n{t['answer']}"
        for t in topics_for(role)
    )
