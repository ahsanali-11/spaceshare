# SpaceShare – Room, Space & Venue Rental App (CS-281)

Flutter + Riverpod + SQLite (offline) + Firebase (online). Source is in `lib/`:

| File | Layer | Contents |
|---|---|---|
| `models.dart` | Domain | Entities + rules (availability/overlap check, Trust Score) |
| `data.dart` | Data | SQLite, Firebase sync queue, auth session, Riverpod providers |
| `screens.dart` | Presentation | All screens |
| `main.dart` | – | App start, Firebase init, theme |

## 1. Generate the Android platform folder (one time)

```bash
cd spaceshare
flutter create --org com.airuni --platforms=android .
rm test/widget_test.dart        # (Windows: del test\widget_test.dart)
flutter pub get
```
`flutter create .` keeps the existing `lib/` and `pubspec.yaml`.

## 2. Android settings

**`android/app/build.gradle(.kts)`**
- `minSdk` → `23`
- Notifications plugin needs desugaring:
  - inside `compileOptions { ... }` add `isCoreLibraryDesugaringEnabled = true` (Groovy: `coreLibraryDesugaringEnabled true`)
  - add `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")` (Groovy: `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'`) inside `dependencies { }`

**`android/app/src/main/AndroidManifest.xml`**: above `<application>` add:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```
and inside `<application>` add the Maps key (**leave empty until you have it**):
```xml
<meta-data android:name="com.google.android.geo.API_KEY" android:value="PASTE_GOOGLE_MAPS_API_KEY_HERE"/>
```

## 3. Firebase (add later)

The app runs **without** Firebase in *demo mode* (local data only, 3 sample listings). To go online:

1. Create a Firebase project, add an Android app with package `com.airuni.spaceshare`.
2. Enable **Authentication → Email/Password**, **Firestore**, and **Storage**.
3. Put `google-services.json` in `android/app/` and add the Google Services Gradle plugin
   (follow Firebase's "Add Firebase to your Flutter app" steps, or run `flutterfire configure`
   and then edit the `Firebase.initializeApp()` line in `lib/main.dart` as the comment there says).
4. For development, use these Firestore rules (tighten them before real use):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    match /{document=**} { allow read, write: if request.auth != null; }
  }
}
```
Storage rules: `allow read, write: if request.auth != null;`

Firestore collections used: `users`, `spaces` (+ `spaces/{id}/booked_days` lock docs), `bookings`, `reviews`.
No composite indexes are needed.

## 4. Run / build

```bash
flutter run
flutter build apk --release     # build/app/outputs/flutter-apk/app-release.apk
```

## Notes
- Offline: browse/search/filter saved listings, create/edit listings and reviews (queued, uploaded when online).
- Online only: booking requests and booking status changes (shows "No Internet Connection" dialog when offline).
- Double-booking protection: Firestore transaction with one lock doc per booked day.
- Payment: cash on arrival, owner presses **Mark paid & confirm**.
