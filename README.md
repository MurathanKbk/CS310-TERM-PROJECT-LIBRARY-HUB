# LibraryHub

CS310 Mobile Application Development, Fall 2026, Group 34

Hasan Demirhan Durmaz, Ongun Arda Münüsoğlu, Javid Ramazanlı and Murathan Kabak

Students can search the catalogue, follow a borrowed book, reserve an available book and check due dates. The Rooms tab shows the study room timetable. A student can book a room for up to two hours, change the time or cancel it.

## Run on Android

We use Flutter 3.47.7 (stable), Dart 3.13.5 and the Android SDK. Open an Android emulator in Android Studio or connect an Android phone with USB debugging enabled. Run these commands from the project folder.

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

If more than one device appears, use `flutter run -d <device-id>`. Sign in online with the test account in the group PDF or sign up with a Sabancı University email address.

## Firebase setup

The app connects to the group's existing Firebase project, `libraryhub-group34`. The Android configuration is in `android/app/google-services.json` and `lib/firebase_options.dart`. No server, seed script or service account is needed to run this copy.

For a separate Firebase project, enable email and password sign-in, create a Firestore database and configure the Android app with FlutterFire. Review [the Firestore rules](docs/firestore.rules) before deploying them to the new project. Add a few documents to `books` using the fields in [Book](lib/models/book.dart). Create documents `rooms/1` through `rooms/4` with a string field called `name`, for example `Study Room 1`. The first booking creates the room's `busy` map. Replacing a room document would erase its timetable.

Profiles, followed books and loans are kept under `users/{uid}`. A room reservation has a private record in `room_reservations` and an occupied time range in the room document. A Firestore transaction checks the latest timetable and updates both records together. Students can see occupied times without seeing who booked them.

## Tests

```sh
flutter analyze
flutter test
```

The tests use fake services, an in-memory Firestore substitute and mock preferences. They run without a Firebase login or internet connection. To check just the room and tab changes, run the following command.

```sh
flutter test test/room_form_test.dart test/room_offline_test.dart test/last_tab_test.dart
```

## Check a booking

1. Open Rooms, choose a room and tap Reserve. Pick tomorrow and a free time such as `17:00 - 18:00`.
2. Confirm the booking. Open My Room Reservations, change the time and check that the new time also appears on Home.
3. Leave the Rooms tab selected. After the data loads, disconnect the device and reopen the app while signed in. The saved timetable and personal bookings should still be visible with a warning.
4. Reconnect and wait for the warning to disappear. Cancel the booking and check that the slot is free. Sign out and check that Back does not reopen a protected screen.

## Offline use and known limitations

Firestore keeps previously loaded room data on the device. Its listeners tell the app when either the timetable or the student's reservations come from the cache. The warning disappears when both lists are current again. Creating, editing and cancelling a booking require a connection so two students cannot take the same slot.

Shared Preferences keeps settings, the last selected tab, recent searches and saved copies of the profile and catalogue. Signing out clears user preferences such as the last tab and recent searches. The theme and language stay on the device.

The first sign-in and first data load need a connection. Book cover images may show a placeholder offline. A saved timetable can change while the phone is offline. Check availability again after reconnecting.

## Release APK

```sh
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. The Android app uses the debug signing key for this course build. The APK belongs in [GitHub Releases](https://github.com/MurathanKbk/CS310-TERM-PROJECT-LIBRARY-HUB/releases). Keep the APK, signing keys and test account credentials out of the repository.
