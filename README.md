# BH Hub (BoardingHouse Hub) - Flutter + Firebase

Milestone 3 build: all screens are built. Rooms and accounts use Firebase;
payments, receipts, readings, and reminders use a clearly marked mock layer.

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
flutter run -d edge
```

(or select your Android emulator).

## 4. Try it

1. Choose Landlord, tap "New to BH Hub? Create an account", and register.
2. Rooms tab > + button > add a room. Add a tenant email to link a tenant.
3. Sign out, register a Tenant account with that same email, and sign in
   with the Tenant role. My Balance shows the linked room.

## Firestore data model

- `users/{uid}`: name, email, role (landlord or tenant), createdAt
- `rooms/{roomId}`: ownerId, name, tenantName, tenantEmail, monthlyRent,
  moveInDate, dueDate, balance, createdAt

Later steps add `payments`, `receipts`, `meterReadings`, `utilityBills`, and
`reminders`, each linked to a room by `roomId`.

## Screens and feature status (Milestone 3: frontend)

All 11 agreed screens are built (11 of 11). Features that use Firebase are
marked Connected. Features that use `lib/mock/mock_store.dart` are Mock: they
work during the demo but are kept in memory only, and each of those screens
shows an orange "MOCK DATA" banner.

| Wireframe | Screen | Status |
|-----------|--------|--------|
| 1 | Login and Role Selection | Connected |
| 2 | Landlord Dashboard | Connected (counts and lists from rooms) |
| 3 | Rooms | Connected |
| 4 | Room Form | Connected |
| 5 | Record Payment | Mock (saving) |
| 6 | Receipt Detail | Mock |
| 7 | Log Meter Readings | Rooms connected, previous readings mock |
| 8 | Utility Charge Summary | Calculation real, applying charges mock |
| 9 | Reminders | Lists connected, sending mock |
| 10 | My Balance | Room and balance connected, receipts and utility mock |
| 11 | Notifications | Mock |

Extra screens: Room Details (Connected, receipts mock).

See `docs/BACKEND_AND_DATABASE.md` for the backend functions, the proposed
Firestore collections, fields, identifiers, and relationships.

## Try the demo flow

1. Register a Landlord, add two rooms with tenant names (Rooms tab, + button).
2. Home > Record Payment > choose a room > Save Payment. The receipt opens and
   the room becomes Paid.
3. Readings tab: enter a total bill and new readings (the previous readings
   are sample values) > Calculate Shares > Apply Charges.
4. Reminders tab: Send Reminder for a room that is due soon or overdue.
5. Sign out, register a Tenant with the email you typed on the room, and sign
   in as Tenant. My Balance shows the balance and receipts, and Notifications
   shows the reminder. (Mock data is shared only while the app keeps running,
   so do not restart the app between steps 2 and 5.)

## Code structure

```
lib/
  main.dart                app setup and providers
  theme/                   colors and theme from the wireframes
  models/                  Room, AppUser, Receipt, ReminderLog, utility models
  services/                Firebase code (auth_service, room_repository)
  controllers/             state: RoomsController, AppNavigation (Provider)
  mock/                    MockStore (mock backend for Milestone 3)
  logic/                   pure logic: utility_calculator
  widgets/                 reusable widgets (InfoCard, StatusChip, MockNotice...)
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
Firestore listener across the tabs, `MockStore` holds the mock data, and
`AppNavigation` remembers the open tab. Form state stays inside each form.

## Notes

- The Room Form has an extra optional "Tenant email" field that is not in
  Wireframe 4. It is how a tenant account is linked to a room.
- Layouts are limited to a readable width on wide screens (`ContentWidth`) and
  use scrolling lists, so they work on phones, emulators, and Edge.
- Run the unit tests with `flutter test`.
