# LibraryHub

CS310 Mobile Application Development, Fall 2026, Group 34.
LibraryHub helps students find library books and reserve study rooms.

Team members: Hasan Demirhan Durmaz, Ongun Arda Münüsoğlu, Javid Ramazanlı, and Murathan Kabak.

## Run the app

This checkout was tested with Flutter **3.47.7** (stable) and Dart **3.13.5**.
Install Flutter and the Android SDK, then start an Android emulator from Android
Studio's Device Manager. From the repository root, run:

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

When several devices are connected, use `flutter run -d <device-id>` with the
Android device ID shown by `flutter devices`.

## Verify the room flow

Use the test account in the group PDF or sign up with a university email.
Open **Browse Rooms**, choose a room and tap **Reserve**. Pick a future date
and enter a 24-hour range such as `17:00 - 19:00`. The form shows booked
times on that day. Confirm, open **Edit Reservation**, then change the time.
Reopen the app and check **Profile > My Room Reservations**. Cancel the
booking to free the time. The bell shows upcoming bookings. Home shows
today's active and upcoming reservations. A second account should see the
occupied times without seeing the first user's personal list.

```sh
dart analyze lib test
flutter test
```

The automated tests substitute an in-memory database at the Firestore boundary.
They do not require credentials or change live records.

## Room data

The four rooms were added once in the Firebase console. For a new database
create documents `rooms/1` through `rooms/4` with a string field `name`
(e.g. `Study Room 1`). Never overwrite the room documents to reseed them.

- `rooms/{roomId}` holds the name and a map named `busy`. Each map entry
  uses a random reservation ID and contains only the start and end in
  milliseconds since the Unix epoch. The map is created on first booking.
- `room_reservations/{id}` holds `userId`, `roomId`, `roomName`, `start`,
  `end` and a server timestamp `createdAt`. The reservation query filters
  by the signed-in user's UID. No manual composite index is required.
- `RoomService` checks the latest room in a transaction. Editing replaces
  the same slot, and cancelling removes the private record and busy interval
  together. Concurrent changes to the room cause Firestore to retry.
- `RoomProvider` listens to both collections and clears subscriptions and
  personal data when sessions change. All room screens use typed models.

The coordinator can merge [the room rules](docs/rooms.rules.txt) with the
other features' rules and test them before publishing. A broad test-mode rule
would override the restrictions. These rules check ownership and the paired
writes. Conflict detection for arbitrary time intervals runs in the app's
transaction. The rules alone do not enforce overlap checks on custom clients.

## Data source and setup (Step 3)

- **Data source:** Cloud Firestore (`books`, `users/{uid}`, `users/{uid}/followed_books`,
  `rooms`, `room_reservations`).
  Authentication uses Firebase Authentication with email and password.
- **Firebase project:** `libraryhub-group34`. The config files are in the
  repository (`lib/firebase_options.dart`, `android/app/google-services.json`,
  `ios/Runner/GoogleService-Info.plist`). No private keys or service-account
  files are committed.
- **Run:** `flutter pub get`, then `flutter run` on an Android emulator or
  iOS simulator. An internet connection is required.
- **Flutter version:** 3.47.7 (Dart 3.13.5).
- **Shared Preferences:** the theme (light/dark) is saved and restored when the
  app is reopened.
- **Test account:** given in the submission PDF.