# Owner app: notifications, order inbox, tips

The same Brandhoop app serves customers and the shop owner. Customers see the
storefront. The owner opens the **Account** tab and taps the version line at the
bottom **7 times**; that opens the owner tools. Nothing in the owner tools is
shown to a customer, and the order inbox is protected by the database rules, not
only by a hidden button.

## What works with no setup (offline, on the phone)

- **Today screen**: greeting, the day's sales tip, an opening checklist in the
  morning and a closing checklist in the evening (ticks reset every day).
- **Sales playbook**: 40+ short tips in Hindi and English by topic (selling,
  gifts, EMI, repair, accessories, social media, customers, money, stock).
- **Reminders** (Android notifications, editable times, each can be switched off):
  morning tip 9:30, follow-up 4:30 pm, closing 8:30 pm, Monday price update,
  Tuesday and Friday post on Instagram, Wednesday Google reviews, Sunday weekly
  review, 1st of month monthly review, optional Thursday message old customers.
- Shortcuts to share the shop link and the Google review link on WhatsApp.

## What needs Firebase (one-time setup, about 20 minutes)

- Owner login with a one-time code (OTP) sent by SMS to 86197 67291 or 72399 38540.
- **Order inbox**: every order, repair, exchange or phone enquiry a customer sends
  from the app is saved to the cloud *and* opens WhatsApp as before. It shows in
  the owner's inbox with New / Seen / Done.
- **Push notification** the moment an enquiry arrives, even when the app is closed.

### Steps

1. Go to https://console.firebase.google.com with the **personal Google account**
   that owns Brandhoop. Create a project (name: `brandhoop`). Analytics can be off.
2. **Add an Android app** to the project. Package name: `in.pallavsharma.brandhoop`.
   Add the two SHA fingerprints printed by the APK build (open the latest run on
   GitHub, Actions, "Signing fingerprints" in the run summary).
3. Download **google-services.json** and put it at `android/app/google-services.json`
   in this repository (or send it to the person maintaining the app). It holds no
   password; it is the app's address book for your project.
4. **Build, Authentication, Sign-in method**: switch on **Phone** and **Anonymous**.
5. **Build, Firestore Database**: create a database, region **asia-south1 (Mumbai)**,
   production mode. Then publish the rules in `backend/firestore.rules`
   (`firebase deploy --only firestore:rules`, or paste into the Rules tab).
6. **Push notifications**: upgrade the project to the **Blaze** plan (a card is
   required; at a single shop's volume the bill is normally ₹0) and deploy the
   function: `firebase deploy --only functions` (code in `backend/functions`).
7. Build and install the new APK. Sign in as owner from the owner tools.

Phone sign-in sends a real SMS. Firebase includes a free monthly allowance; an
owner who signs in once and stays signed in uses almost none of it.

### Tests

`backend/tests/rules.test.cjs` checks the database rules against the Firebase
emulator (21 checks: customers can only drop a message in; only the shop numbers
can read, change or delete; every other collection is closed). Run:
`cd backend/tests && npm install && npm test`.

### Changing the owner numbers

The numbers are in three places that must match: `OwnerConfig.phones` in
`lib/services/owner_session.dart`, `ownerNumbers()` in `backend/firestore.rules`,
and nothing else (the function sends to whichever phones signed in as owner).

## Not built yet

Managing prices, stock and offers from inside the app (use the web admin at
`/admin/` meanwhile), staff accounts, order status visible to customers, and
sending a customer's phone number with an order. See the list in the pull
request / hand-over message.
