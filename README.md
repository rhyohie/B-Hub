# BH Hub (BoardingHouse Hub) - Flutter + Firebase

Flutter rental-management app using Firebase Authentication and Cloud Firestore.
Rooms, accounts, payments, receipts, meter readings, utility charges, and
in-app reminders are persisted in Firestore.

## 1. Create the Flutter project

Run `flutter doctor` first and fix anything it reports. Then:

```
flutter create --org com.bhhub --project-name bh_hub bh_hub
cd bh_hub
flutter pub add firebase_core firebase_auth cloud_firestore provider intl
```

Copy the `lib` and `test` folders from this zip into `bh_hub`, and replace
the existing files. Copy `firestore.rules` into the project root as well.

## 2. Create the Firebase project (no billing needed)

1. Open https://console.firebase.google.com and create a project (Spark plan).
2. Build > Authentication > Get started > Sign-in method > enable Email/Password.
3. Build > Firestore Database > Create database. Pick the region closest to you.
   Start in production mode, then open the Rules tab, paste the contents of
   `firestore.rules`, and press Publish.

## 3. Connect the app to Firebase

```
dart pub global activate flutterfire_cli
flutterfire configure
```

Choose your Firebase project and the platforms you will run (for example
Android and Web). This creates `lib/firebase_options.dart`, which `main.dart`
imports. Then run:

```
firebase.cmd deploy --project b-hub-718ec --only firestore
flutter run -d edge
```

The deploy publishes the Firestore security rules and required composite
indexes for the B-Hub Firebase project.

(or select your Android emulator).

## 4. Try it

1. Choose Landlord, tap "New to BH Hub? Create an account", and register.
2. Rooms tab > + button > add a room. Add a tenant email to link a tenant.
3. Sign out, register a Tenant account with that same email, and sign in
   with the Tenant role. My Balance shows the linked room.

## Firestore data model

- `users/{uid}`: name, email, role (landlord or tenant), createdAt
- `rooms/{roomId}`: ownerId, name, tenantName, tenantEmail, monthlyRent,
  moveInDate, dueDate, nextRentChargeDate, rentScheduleVersion, rentBalance,
  electricBalance, waterBalance, createdAt
- `payments/{paymentId}` and `receipts/{receiptId}`: payment history and
  immutable receipt details
- `utilityBills/{billId}` and `meterReadings/{readingId}`: billing totals,
  room usage, and allocated charges
- `reminders/{reminderId}`: tenant-scoped in-app notification and send time

## Screens and backend status

All 11 agreed screens are built (11 of 11), with the backend flows connected
to Firestore. Reminders create in-app notification records; they do not send
email, SMS, or push notifications.

| Wireframe | Screen | Status |
|-----------|--------|--------|
| 1 | Login and Role Selection | Connected |
| 2 | Landlord Dashboard | Connected (counts and lists from rooms) |
| 3 | Rooms | Connected |
| 4 | Room Form | Connected |
| 5 | Record Payment | Connected (atomic payment, receipt, and balance update) |
| 6 | Receipt Detail | Connected |
| 7 | Log Meter Readings | Connected (last reading persisted) |
| 8 | Utility Charge Summary | Connected (bill, readings, and balances updated atomically) |
| 9 | Reminders | Connected (in-app reminders and send-time logs) |
| 10 | My Balance | Connected (room balance, receipts, and utility charges) |
| 11 | Notifications | Connected (tenant-scoped in-app reminders) |

Extra screens: Room Details (Connected, including persisted receipts).

See `docs/BACKEND_AND_DATABASE.md` for the backend functions, the
Firestore collections, fields, identifiers, and relationships.

## Try the app

1. Register a Landlord, add rooms with tenant names and tenant email addresses.
2. Home > Record Payment > choose a room > Save Payment. The payment, receipt,
   and updated balance are saved together.
3. Readings tab: enter a total bill and new readings > Calculate Shares > Apply
   Charges. The utility bill, readings, and balance updates are saved together.
   When adding a room, enter its current meter value as the starting reading
   if the meter is already in use; blank means a new meter starting at 0.
4. Reminders tab: Send Reminder for a room that is due soon or overdue. The
   reminder appears in the linked tenant account's Notifications tab.
5. Sign out, register a Tenant with the email you typed on the room, and sign
   in as Tenant. My Balance shows the balance and receipts, and Notifications
   shows saved reminders. Data persists across app restarts.

## Code structure

```
lib/
  main.dart                app setup and providers
  theme/                   colors and theme from the wireframes
  models/                  Room, AppUser, Receipt, ReminderLog, utility models
  services/                Firebase code (auth_service, room_repository,
                           backend_repository)
  controllers/             state: RoomsController, AppNavigation (Provider)
  logic/                   pure logic: utility_calculator
  widgets/                 reusable widgets (InfoCard, StatusChip...)
  screens/
    auth_gate.dart, login_screen.dart
    landlord/              dashboard, rooms, room form/detail, payment,
                           readings, utility summary, reminders, shell
    tenant/                my balance, notifications, shell
    shared/                receipt screen
  utils/                   formatting helpers
test/                      unit tests (flutter test)
docs/                      backend and database approach
firestore.rules            security rules
```

State handling: Provider with ChangeNotifier. `RoomsController` shares one
Firestore listener across the tabs, and `AppNavigation` remembers the open tab.
`BackendRepository` performs persisted backend operations. Form state stays
inside each form.

## Notes

- The Room Form has an extra optional "Tenant email" field that is not in
  Wireframe 4. It is how a tenant account is linked to a room.
- Layouts are limited to a readable width on wide screens (`ContentWidth`) and
  use scrolling lists, so they work on phones, emulators, and Edge.
- Run the unit tests with `flutter test`.
