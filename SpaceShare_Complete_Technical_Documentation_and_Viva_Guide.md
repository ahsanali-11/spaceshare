# SpaceShare — Complete Technical Documentation & Code Learning Guide

**Course:** Mobile Computing (CS-281) — Air University Islamabad  
**Framework:** Flutter & Dart 3.x | **State Management:** Riverpod (`flutter_riverpod`) | **Backend:** Firebase (Auth, Firestore, Storage) | **Local DB:** Drift (SQLite) | **Maps:** OpenStreetMap (`flutter_map`)

---

## Table of Contents

- [PART 1 — UNDERSTANDING THE PROJECT](#part-1--understanding-the-project)
  - [1. Project Introduction](#1-project-introduction)
  - [2. Complete Project Architecture](#2-complete-project-architecture)
- [PART 2 — FILE-BY-FILE CODE EXPLANATION](#part-2--file-by-file-code-explanation)
  - [3. Complete Project Folder Structure & File Guide](#3-complete-project-folder-structure--file-guide)
- [PART 3 — FLUTTER AND DART FUNDAMENTALS USED IN MY CODE](#part-3--flutter-and-dart-fundamentals-used-in-my-code)
  - [4. Programming Concepts Explained from SpaceShare](#4-programming-concepts-explained-from-spaceshare)
- [PART 4 — RIVERPOD AND STATE MANAGEMENT](#part-4--riverpod-and-state-management)
  - [5. Deep Explanation of Riverpod & State Flow](#5-deep-explanation-of-riverpod--state-flow)
- [PART 5 — AUTHENTICATION AND USER ROLES](#part-5--authentication-and-user-roles)
  - [6. Complete Authentication Flow & Roles](#6-complete-authentication-flow--roles)
- [PART 6 — FIREBASE AND DATABASE](#part-6--firebase-and-database)
  - [7. Firebase Integration](#7-firebase-integration)
  - [8. Local Database — Drift and SQLite](#8-local-database--drift-and-sqlite)
  - [9. Local and Cloud Data Flow & Proposal Comparison](#9-local-and-cloud-data-flow--proposal-comparison)
- [PART 7 — BOOKING SYSTEM AND STATE MACHINE](#part-7--booking-system-and-state-machine)
  - [10. Complete Booking Workflow](#10-complete-booking-workflow)
  - [11. Booking State Machine](#11-booking-state-machine)
- [PART 8 — MAPS, NATIVE LAUNCHER, CONNECTIVITY & NOTIFICATIONS](#part-8--maps-native-launcher-connectivity--notifications)
  - [12. Maps, Location, Connectivity & Notifications](#12-maps-location-connectivity--notifications)
- [PART 9 — HOW EVERYTHING CONNECTS](#part-9--how-everything-connects)
  - [13. Complete Application Data Flow (Scenarios A–F)](#13-complete-application-data-flow-scenarios-af)
- [PART 10 — CODE UNDERSTANDING AND VIVA PREPARATION](#part-10--code-understanding-and-viva-preparation)
  - [14. Important Code Snippets Explained](#14-important-code-snippets-explained)
  - [15. 55 Viva Questions and Answers](#15-55-viva-questions-and-answers)

---

# PART 1 — UNDERSTANDING THE PROJECT

## 1. Project Introduction

### What SpaceShare Is
**SpaceShare** is a Flutter mobile (and web-capable) application for renting **guest rooms** and **event venues** locally. Instead of relying on expensive hotels or informal word-of-mouth, property owners publish spaces with photos, pricing per day, capacity, house rules, blocked dates, WhatsApp contact, and a pinned map location. Renters browse or search spaces (online or offline), inspect availability, contact the host on WhatsApp, and submit booking requests.

### What Problem It Solves
1. **High Hotel Costs:** Travelers and students need affordable short-stay rooms.
2. **Hard-to-Find Event Venues:** Families struggle to compare venue capacity, daily pricing, and open dates.
3. **Unused Property:** Homeowners and venue managers lack a simple local platform with cash-on-arrival payment.
4. **Double Bookings & Weak Internet:** Manual booking records cause date conflicts, and online-only apps fail when internet drops while browsing.

### Primary Objectives
- Keep UI screens, business rules, and database/network code cleanly separated.
- Use one unified booking engine for both `room` and `venue` listings.
- Support offline browsing, search, and filtering of previously cached listings via SQLite.
- Prevent double bookings using atomic Cloud Firestore transactions.
- Track mutual Trust Scores (`0–100`) and space star ratings.

### Two User Roles & Functionalities
Each account registers as either a **Renter** or an **Owner** at sign-up (`AuthScreen`), and its role stays fixed to prevent self-booking or mixed history:

- **Renter (`UserRole.renter`):**
  - Browse all active listings in a card list or on an interactive OpenStreetMap (`ExploreScreen`).
  - Search by title/city and filter by category (`All`, `Guest rooms`, `Venues`) — works online and offline.
  - View listing photos (with tap-to-zoom), host info + Trust Score, star rating, street address, house rules, red unavailable date ranges, and map pin (`SpaceDetailsScreen`).
  - Contact the owner directly on WhatsApp or open directions in Google Maps (`ExternalLauncher`).
  - Submit booking requests with automatic date-availability checks and online connectivity checks (`BookingScreen`).
  - Track booking statuses, cancel pending/approved bookings, and leave 1–5 star reviews on confirmed/completed bookings (`BookingsScreen`).
  - Upload a profile picture and view Trust Score (`ProfileScreen`).

- **Owner (`UserRole.owner`):**
  - View all active listings they own (`OwnerDashboardScreen`).
  - Create, edit, and archive listings with multiple photos, street address, WhatsApp number, price per day, capacity, house rules, blocked dates, and map pin (`ManageListingScreen`).
  - Receive booking requests showing the requester's name, dates, total price, and note (`BookingsScreen`).
  - Approve or reject pending requests, mark approved requests as paid & confirmed (*cash on arrival*), mark confirmed bookings as completed, and leave mutual reviews for renters.
  - Upload a profile picture and view Trust Score (`ProfileScreen`).

---

## 2. Complete Project Architecture

SpaceShare follows a **3-Layer Clean Architecture** combined with **Riverpod** for state management and the **Repository Pattern** for data access:

```
┌──────────────────────────────────────────────────────────────────────┐
│  PRESENTATION LAYER (lib/screens/*, lib/core/*)                      │
│  Flutter UI Widgets, Navigation, Form Validation, StreamBuilder      │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ watches / reads / invalidates
┌───────────────────────────────▼──────────────────────────────────────┐
│  STATE MANAGEMENT (lib/providers/app_providers.dart)                 │
│  Riverpod: Provider, StateProvider, FutureProvider, .family          │
└──────────────┬────────────────────────────────┬──────────────────────┘
               │                                │
               ▼                                ▼
┌──────────────────────────────┐  ┌────────────────────────────────────┐
│  DATA LAYER (lib/data/*)     │  │  DOMAIN LAYER (lib/domain/*)       │
│  - SpaceShareRepository      │─▶│  Pure Dart (NO Flutter/Firebase)   │
│  - FirebaseService           │  │  - models.dart (AppUser, Space,    │
│  - LocalDatabase (Drift)     │  │    Booking, Review, enums)         │
│  - NotificationService       │  │  - booking_logic.dart (rules)      │
└──────────────────────────────┘  └────────────────────────────────────┘
```

### How Each Concept Is Implemented in SpaceShare
- **Domain Layer (`lib/domain/`):** Contains pure Dart classes (`models.dart`, `booking_logic.dart`). Notice there are **zero** `flutter/material.dart` or `cloud_firestore` imports here. This makes business rules unit-testable with `flutter test`.
- **Data Layer (`lib/data/`):** Contains `FirebaseService` (remote cloud), `LocalDatabase` (local SQLite via Drift), `SpaceShareRepository` (coordinates online vs. offline), and `NotificationService`.
- **Presentation Layer (`lib/screens/`, `lib/core/`):** Contains all 9 screens plus reusable UI helpers (`SpaceMap`, `SpaceImage`, `ExternalLauncher`).
- **Dependency Injection:** In `main.dart`, a single `LocalDatabase` and `SpaceShareRepository` are created and injected into `ProviderScope(overrides: [...])`. Any screen can then access them via `ref.watch(repositoryProvider)` without creating duplicate database connections.
- **Repository Pattern (Honest Implementation Note):** `SpaceShareRepository` (`lib/data/repository.dart`) mediates between `FirebaseService` (remote) and `LocalDatabase` (local) for loading/caching spaces. However, it is a **concrete class** (there is no abstract `IRepository` interface), and several screens (`AuthScreen`, `ManageListingScreen`, `BookingScreen`, `BookingsScreen`, `ProfileScreen`) call `FirebaseService()` or `FirebaseFirestore.instance` directly rather than going through `SpaceShareRepository`.

---

# PART 2 — FILE-BY-FILE CODE EXPLANATION

## 3. Complete Project Folder Structure & File Guide

```
spaceshare/
├── android/
│   └── app/
│       ├── build.gradle.kts                      # Android SDK config & core library desugaring
│       ├── google-services.json                  # Firebase Android client config (spaceshare-5d11e)
│       └── src/main/
│           ├── AndroidManifest.xml               # Permissions (Internet, GPS) & URL <queries>
│           └── kotlin/com/ahsan/spaceshare/
│               └── MainActivity.kt               # Native MethodChannel for WhatsApp & Maps URLs
├── lib/
│   ├── main.dart                                 # App entry point, Firebase/SQLite init, ProviderScope
│   ├── firebase_options.dart                     # Generated FirebaseOptions for Android & Web
│   ├── core/
│   │   ├── app.dart                              # SpaceShareApp (MaterialApp & Material 3 theme)
│   │   ├── external_launcher.dart                # WhatsApp & Google Maps launcher + phone formatter
│   │   ├── space_image.dart                      # Renders network URLs or base64 data URIs
│   │   └── space_map.dart                        # Reusable OpenStreetMap widget (flutter_map)
│   ├── domain/
│   │   ├── models.dart                           # AppUser, Space, Booking, Review, UserRole, BookingStatus
│   │   └── booking_logic.dart                    # Pure Dart rules (totals, overlaps, ranges, trust score)
│   ├── data/
│   │   ├── firebase_service.dart                 # Auth, Firestore CRUD/transactions, Storage uploads
│   │   ├── local_database.dart                   # Drift SQLite table (CachedSpaces) & queries
│   │   ├── local_database.g.dart                 # Generated Drift boilerplate (do not edit)
│   │   ├── repository.dart                       # Online-first loadSpaces() with SQLite offline fallback
│   │   └── notification_service.dart             # Local Android notifications via flutter_local_notifications
│   ├── providers/
│   │   └── app_providers.dart                    # All Riverpod providers (user, offline flag, spaces)
│   └── screens/
│       ├── auth_screen.dart                      # Login & Sign-up with role selection
│       ├── home_screen.dart                      # Role-based 3-tab NavigationBar shell
│       ├── explore_screen.dart                   # Renter search, category filter, cards & map view
│       ├── space_details_screen.dart             # Photo carousel, host Trust Score, WhatsApp, red dates, map
│       ├── booking_screen.dart                   # Date picker, connectivity guard, atomic booking submit
│       ├── bookings_screen.dart                  # Real-time bookings list, status actions & review dialog
│       ├── owner_dashboard_screen.dart           # Owner welcome screen & active listings list
│       ├── manage_listing_screen.dart            # Create/edit/archive listing, multi-photo, map pin
│       └── profile_screen.dart                   # Avatar upload, Trust Score, Account type, Logout
├── test/
│   ├── booking_logic_test.dart                   # Unit tests for BookingLogic rules
│   └── models_and_launcher_test.dart             # Unit tests for model serialization & phone formatting
├── web/index.html                                # Web entry HTML
├── firebase.json                                 # FlutterFire project mapping (spaceshare-5d11e)
└── pubspec.yaml                                  # Dependencies & dev_dependencies
```

### Detailed File-by-File Breakdown

1. **`lib/main.dart`**
   - **Purpose:** Application entry point.
   - **Contains:** `Future<void> main()`.
   - **What it does:** Calls `WidgetsFlutterBinding.ensureInitialized()`, initializes Firebase (`DefaultFirebaseOptions.currentPlatform`) and `NotificationService.init()`, creates `LocalDatabase()` and `SpaceShareRepository`, and launches `SpaceShareApp` wrapped in `ProviderScope` with `databaseProvider` and `repositoryProvider` overrides.
   - **Dependencies:** `firebase_core`, `flutter_riverpod`, `app.dart`, `local_database.dart`, `notification_service.dart`, `repository.dart`, `firebase_options.dart`, `app_providers.dart`.

2. **`lib/core/app.dart`**
   - **Purpose:** Root Material 3 widget.
   - **Contains:** `SpaceShareApp` (`StatelessWidget`), static colors `navy` (`#12345A`) and `teal` (`#159D98`).
   - **Returns:** `MaterialApp` configured with `ColorScheme.fromSeed(seedColor: navy)`, light slate background `#F8FAFC`, and `home: const AuthScreen()`.

3. **`lib/core/external_launcher.dart`**
   - **Purpose:** Opens external WhatsApp chats and Google Maps directions.
   - **Contains:** `ExternalLauncher` with `MethodChannel('com.ahsan.spaceshare/launcher')`, `normalizePhoneForWhatsApp(String)`, `openWhatsApp(...)`, `openGoogleMaps(...)`, and `_launch(...)`.
   - **How it works:** Formats local 11-digit Pakistani numbers (`03001234567` → `923001234567`), tries `whatsapp://send?phone=...` via Android's `MethodChannel`, falls back to `https://wa.me/...`, and copies the link to clipboard on Web or if launching fails.
   - **Used by:** `SpaceDetailsScreen`, `ManageListingScreen` (phone validation), `models_and_launcher_test.dart`.

4. **`lib/core/space_image.dart`**
   - **Purpose:** Unified image renderer for listings and avatars.
   - **Contains:** `SpaceImage` (`StatelessWidget`).
   - **What it does:** Checks if `source` starts with `data:image/` (decodes base64 with `base64Decode` and renders `Image.memory`), otherwise if non-empty renders `Image.network`, and falls back to a styled `home_work` icon container on error or empty URL.

5. **`lib/core/space_map.dart`**
   - **Purpose:** Reusable OpenStreetMap widget.
   - **Contains:** `SpaceMap` (`StatelessWidget`) taking `center`, `markers`, `zoom`, `controller`, and optional `onTap`.
   - **Used by:** `ExploreScreen`, `SpaceDetailsScreen`, `ManageListingScreen`.

6. **`lib/domain/models.dart`**
   - **Purpose:** Core data structures and JSON/Map serialization.
   - **Contains:**
     - Enums: `UserRole { renter, owner }`, `BookingStatus { pending, approved, confirmed, completed, rejected, cancelled }`.
     - `AppUser`: `id`, `name`, `email`, `role`, `trustScore` (default `50`), `photoUrl`, plus `copyWith()`, `toMap()`, `fromMap(map, {docId})`.
     - `Space`: `id`, `ownerId`, `title`, `description`, `category`, `city`, `price`, `capacity`, `imageUrl`, `imageUrls`, `isArchived`, `latitude`, `longitude`, `rules`, `blockedDates`, `address`, `contactPhone`, `ownerName`, `averageRating`, `reviewCount`, plus getters `allImages` and `resolvedCoordinates` (city-center fallback).
     - `Booking`: `id`, `spaceId`, `spaceTitle`, `renterId`, `ownerId`, `startDate`, `endDate`, `totalPrice`, `status`, `note`, `renterName`, `createdAt`.
     - `Review`: `id`, `bookingId`, `spaceId`, `reviewerId`, `targetUserId`, `rating`, `comment`, `createdAt`.

7. **`lib/domain/booking_logic.dart`**
   - **Purpose:** Pure Dart business rules.
   - **Methods:**
     - `overlaps(aStart, aEnd, bStart, bEnd)` → `bool`
     - `calculateTotal(space, start, end)` → `double` (normalizes to midnight, minimum 1 day)
     - `datesBetween(start, end)` → `List<String>` (`YYYY-MM-DD` keys)
     - `formatDateKey(d)` → `String`
     - `groupDateRanges(dateKeys)` → `List<String>` (merges consecutive dates into `start → end`)
     - `canReview(status)` → `bool` (`confirmed` or `completed`)
     - `calculateTrustScore(currentScore, rating)` → `int` (`(rating - 3) * 4`, clamped `0..100`)

8. **`lib/data/firebase_service.dart`**
   - **Purpose:** Encapsulates Firebase Auth, Cloud Firestore, and Firebase Storage calls.
   - **Key methods:**
     - Auth: `signIn`, `signUp`, `signOut`, `currentUser`.
     - Users: `saveUser`, `getUser`.
     - Images: `_uploadImage` (uploads to Firebase Storage, falls back to base64 if `object-not-found` and `<= 300 KB`), `uploadProfileImage`, `uploadSpaceImage`, `uploadSpaceImages`.
     - Spaces: `saveSpace`, `archiveSpace`, `getSpaces`, `getOwnerSpaces`, `getBookedDates`.
     - Bookings: `createBookingWithOverlapCheck` (Firestore transaction), `releaseBookingDates` (Firestore batch delete), `getBookings`, `updateBookingStatus`.
     - Reviews: `submitReview` (Firestore transaction preventing duplicate reviews, updating target user's `trustScore`, and updating the space's `averageRating` & `reviewCount`).

9. **`lib/data/local_database.dart` & `local_database.g.dart`**
   - **Purpose:** Local SQLite database using Drift.
   - **Contains:** `CachedSpaces` table (10 columns) and `LocalDatabase` (`getCachedSpaces()`, `saveSpaces()`, `replaceSpaces()`).

10. **`lib/data/repository.dart`**
    - **Purpose:** Coordinates online Firestore and offline SQLite for `Space` listings.
    - **Contains:** `SpaceShareRepository` with `loadSpaces({onOfflineChanged})` and `createSpace(space)`.

11. **`lib/data/notification_service.dart`**
    - **Purpose:** Local Android push-style notifications.
    - **Contains:** `NotificationService.init()` and `showBookingAlert(title, body)` (no-op on Web).

12. **`lib/providers/app_providers.dart`**
    - **Purpose:** Central Riverpod state definitions.
    - **Contains:** `databaseProvider`, `repositoryProvider`, `currentUserProvider`, `isOfflineModeProvider`, `spacesProvider`, `ownerSpacesProvider`.

13. **`lib/screens/auth_screen.dart`**
    - **Purpose:** Login & Sign-up screen.
    - **Key logic:** `submit()` validates name, email (`@`), and password (`>= 6` on sign-up), calls `FirebaseService.signUp`/`signIn`, creates or loads `AppUser` in Firestore, updates `currentUserProvider`, and navigates to `HomeScreen`.

14. **`lib/screens/home_screen.dart`**
    - **Purpose:** Main 3-tab navigation shell.
    - **Key logic:** Watches `currentUserProvider` and renders either `[ExploreScreen, BookingsScreen, ProfileScreen]` for renters or `[OwnerDashboardScreen, BookingsScreen, ProfileScreen]` for owners.

15. **`lib/screens/explore_screen.dart`**
    - **Purpose:** Renter home screen.
    - **Key logic:** Watches `spacesProvider` and `isOfflineModeProvider`, shows an offline `MaterialBanner` if offline, filters spaces in-memory by search query and category chips, and toggles between full-width `SpaceImage` cards and `SpaceMap` price-tag pins.

16. **`lib/screens/space_details_screen.dart`**
    - **Purpose:** Full listing detail page.
    - **Key logic:** Shows swipeable `PageView` photo carousel (tap to zoom via `InteractiveViewer`), star rating, live host card via `FutureBuilder<AppUser?>`, street address, house rules, WhatsApp card, red `groupDateRanges` chips via `FutureBuilder<List<String>>`, `SpaceMap` + "Open in Google Maps" button, and "Request booking" button.

17. **`lib/screens/booking_screen.dart`**
    - **Purpose:** Renter booking request form.
    - **Key logic:** Loads booked dates (`getBookedDates`), disables unavailable dates in `showDatePicker` (`selectableDayPredicate`), checks `Connectivity().checkConnectivity()`, computes total via `BookingLogic.calculateTotal`, runs `createBookingWithOverlapCheck`, and fires `NotificationService.showBookingAlert`.

18. **`lib/screens/bookings_screen.dart`**
    - **Purpose:** Real-time booking management for both roles.
    - **Key logic:** Uses `StreamBuilder` on `bookings` filtered by `ownerId` or `renterId`, sorts newest-first (`createdAt ?? startDate`), displays colored status badges + action buttons (`Approve`, `Reject`, `Mark paid & confirm`, `Mark completed`, `Cancel booking`, `Leave review`), and opens a 1–5 star review dialog.

19. **`lib/screens/owner_dashboard_screen.dart`**
    - **Purpose:** Owner home screen.
    - **Key logic:** Greets the owner, links to `ManageListingScreen` to create a listing, and watches `ownerSpacesProvider(user.id)` to list the owner's active spaces for editing.

20. **`lib/screens/manage_listing_screen.dart`**
    - **Purpose:** Create, edit, or archive a listing.
    - **Key logic:** Validates mandatory photo, title, description, city, street address, 10+ digit phone, positive price/day, and capacity `>= 1`. Supports `pickMultiImage`, blocked-date chips, tap-to-pin `SpaceMap` + `Geolocator`, uploads images, saves to Firestore, and invalidates `spacesProvider` & `ownerSpacesProvider`.

21. **`lib/screens/profile_screen.dart`**
    - **Purpose:** User profile & account info.
    - **Key logic:** Tap avatar to upload profile photo (`uploadProfileImage` + `saveUser`), displays Trust Score, read-only Account type (`RENTER`/`OWNER`), and Logout button.

22. **`android/app/src/main/kotlin/com/ahsan/spaceshare/MainActivity.kt` & `AndroidManifest.xml` & `build.gradle.kts`**
    - `MainActivity.kt` implements `MethodChannel("com.ahsan.spaceshare/launcher")` to open external URLs (`Intent.ACTION_VIEW`).
    - `AndroidManifest.xml` declares `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, and `<queries>` for `whatsapp` and `https`.
    - `build.gradle.kts` sets `applicationId = "com.ahsan.spaceshare"`, enables `isCoreLibraryDesugaringEnabled = true`, and adds `desugar_jdk_libs:2.1.4` for `flutter_local_notifications`.

---

# PART 3 — FLUTTER AND DART FUNDAMENTALS USED IN MY CODE

## 4. Programming Concepts Explained from SpaceShare

1. **Classes & Objects:** Every entity (`AppUser`, `Space`, `Booking`, `Review` in `models.dart`) and every screen (`AuthScreen`, `ExploreScreen`) is a class; `LocalDatabase()` and `FirebaseService()` are instantiated as objects.
2. **Constructors (`const`, named, factory):**
   - `const Space({...})` in `models.dart` uses named parameters with `required` for mandatory fields and defaults (`this.trustScore = 50`) for optional ones.
   - `factory AppUser.fromMap(...)` is a factory constructor that converts a Firestore `Map<String, dynamic>` into an `AppUser` object.
3. **Null Safety (`?`, `??`, `!`):**
   - `final double? latitude;` in `Space` allows a listing to exist without coordinates; `??` provides safe defaults in `fromMap` (e.g. `(map['name'] as String?) ?? ''`) so missing Firestore fields never crash with a `TypeError`.
4. **`final`, `const`, `late`:**
   - `final` is used on immutable model fields and widget properties (`final Space space;`).
   - `const` is used on compile-time constant widgets (`const Icon(Icons.search)`).
   - `late` is used in `ManageListingScreen` (`late final TextEditingController title;`) because controllers are initialized inside `initState()` using `widget.existingSpace`.
5. **Collections (`List`, `Map`, `Set`):**
   - `List<Space>` holds loaded listings; `Map<String, Object?>` is returned by `toMap()` for Firestore; `Set<String>` (`{...widget.space.blockedDates, ..._bookedDates}`) deduplicates unavailable dates in `BookingScreen`.
6. **`Future` & `async` / `await`:**
   - Network and database calls take time, so functions like `Future<List<Space>> getSpaces() async` return a `Future` and use `await` to pause without freezing the UI thread.
7. **`Stream` & `StreamBuilder`:**
   - `BookingsScreen` passes `FirebaseFirestore.instance.collection('bookings').where(...).snapshots()` to a `StreamBuilder`. Whenever Firestore changes, the stream emits a new `QuerySnapshot` and `StreamBuilder` rebuilds automatically.
8. **Exception Handling (`try` / `catch` / `finally`):**
   - `AuthScreen.submit()` catches `FirebaseAuthException`, `FirebaseException` (handling `unavailable` / client offline), and generic `catch (e)`, using `finally` to always reset `loading = false`.
9. **StatelessWidget vs. StatefulWidget & Lifecycle:**
   - `SpaceDetailsScreen` is `StatelessWidget` (no mutable local state).
   - `AuthScreen`, `BookingScreen`, `ManageListingScreen` are `StatefulWidget` / `ConsumerStatefulWidget` because they manage `TextEditingController`s, loading flags, and selected dates, initializing in `initState()` and freeing memory in `dispose()`.
10. **Navigation (`Navigator.push`, `pushReplacement`, `pushAndRemoveUntil`):**
    - `AuthScreen` uses `pushReplacement` so pressing Back from `HomeScreen` doesn't return to login.
    - `ProfileScreen` logout uses `pushAndRemoveUntil(..., (_) => false)` to clear the entire back stack.

---

# PART 4 — RIVERPOD AND STATE MANAGEMENT

## 5. Deep Explanation of Riverpod & State Flow

### Why State Management Is Needed
Screens like `ProfileScreen`, `HomeScreen`, `ExploreScreen`, and `OwnerDashboardScreen` need to share data (who is logged in, whether the app is offline, and the current list of spaces) without passing callbacks manually through every constructor.

### Every Provider in `lib/providers/app_providers.dart`

| Provider | Type | Manages | Consumed By |
|---|---|---|---|
| `databaseProvider` | `Provider<LocalDatabase>` | Single SQLite instance (overridden in `main.dart`) | `main.dart` (injected into `SpaceShareRepository`) |
| `repositoryProvider` | `Provider<SpaceShareRepository>` | Single repository instance (overridden in `main.dart`) | `spacesProvider` |
| `currentUserProvider` | `StateProvider<AppUser?>` | Currently logged-in user (`null` when logged out) | `AuthScreen`, `HomeScreen`, `ProfileScreen`, `BookingScreen` |
| `isOfflineModeProvider` | `StateProvider<bool>` | `true` when `loadSpaces()` fell back to SQLite | `spacesProvider`, `ExploreScreen` |
| `spacesProvider` | `FutureProvider<List<Space>>` | Async list of all active spaces | `ExploreScreen`, `ManageListingScreen` (invalidates) |
| `ownerSpacesProvider` | `FutureProvider.family<List<Space>, String>` | Active spaces for a specific `ownerId` | `OwnerDashboardScreen`, `ManageListingScreen` & `ProfileScreen` (invalidate) |

*(Note: `StreamProvider`, `NotifierProvider`, `StateNotifierProvider`, and `ref.listen()` are **not** used in this project; real-time bookings use Flutter's `StreamBuilder` directly.)*

### `ref.watch()` vs `ref.read()` vs `ref.invalidate()`
- **`ref.watch(provider)`** (used inside `build()`): Subscribes to the provider and rebuilds the widget whenever its value changes (e.g., `final spaces = ref.watch(spacesProvider);` in `ExploreScreen`).
- **`ref.read(provider)`** (used inside button callbacks like `submit()` or `onPressed`): Reads the current value once without subscribing to rebuilds (e.g., `ref.read(currentUserProvider.notifier).state = profile;` in `AuthScreen`).
- **`ref.invalidate(provider)`**: Marks a `FutureProvider` as stale so it re-fetches fresh data (e.g., `ManageListingScreen` calls `ref.invalidate(spacesProvider)` after saving a listing).

### Three Real State-Flow Examples
1. **Login State:** User taps **Login** in `AuthScreen` → `FirebaseService.signIn()` & `getUser()` → `ref.read(currentUserProvider.notifier).state = profile` → `Navigator.pushReplacement` to `HomeScreen` → `HomeScreen` calls `ref.watch(currentUserProvider)` and builds Renter or Owner tabs.
2. **Creating a Space:** Owner taps **Save listing** in `ManageListingScreen` → uploads photos + saves `Space` to Firestore → calls `ref.invalidate(spacesProvider)` and `ref.invalidate(ownerSpacesProvider(user.id))` → pops back to `OwnerDashboardScreen`, which immediately re-fetches and displays the new listing.
3. **Profile Photo Update:** User taps avatar in `ProfileScreen` → `uploadProfileImage()` + `saveUser(updatedUser)` → `ref.read(currentUserProvider.notifier).state = updatedUser` → `ProfileScreen` (watching `currentUserProvider`) rebuilds immediately with the new avatar.

---

# PART 5 — AUTHENTICATION AND USER ROLES

## 6. Complete Authentication Flow & Roles

- **Initialization:** `main.dart` calls `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);`.
- **Sign Up (`creating == true`):** `AuthScreen.submit()` validates name, email, and password (`>= 6` chars), calls `FirebaseService.signUp()` (`createUserWithEmailAndPassword`), gets `user.uid`, creates `AppUser` with the chosen `UserRole`, and saves it to Firestore `users/{uid}`.
- **Login (`creating == false`):** Calls `FirebaseService.signIn()` (`signInWithEmailAndPassword`), fetches `users/{uid}` via `getUser(uid)` (creating/repairing the doc if missing), sets `currentUserProvider`, and navigates to `HomeScreen`.
- **Logout:** `ProfileScreen` calls `await FirebaseAuth.instance.signOut()`, clears `currentUserProvider` (`null`), invalidates `ownerSpacesProvider`, and resets navigation to `AuthScreen`.
- **App Restart Note:** `SpaceShareApp` always sets `home: const AuthScreen()`. Although `shared_preferences` is listed in `pubspec.yaml`, auto-login on app restart and Phone OTP login are **not** implemented in the current code.
- **Role Enforcement:** Roles (`renter` / `owner`) are stored in `users/{uid}.role` and enforced in the UI by `HomeScreen` (routing to `ExploreScreen` vs. `OwnerDashboardScreen`) and `BookingsScreen` (querying `renterId` vs. `ownerId` and showing role-specific buttons).

---

# PART 6 — FIREBASE AND DATABASE

## 7. Firebase Integration

- **Firebase Authentication:** Email/password auth in `FirebaseService` (`signIn`, `signUp`, `signOut`).
- **Cloud Firestore:** Stores 4 top-level collections + 1 subcollection:
  - `users/{uid}`: `id`, `name`, `email`, `role`, `trustScore`, `photoUrl`
  - `spaces/{spaceId}`: `id`, `ownerId`, `ownerName`, `title`, `description`, `category`, `city`, `address`, `contactPhone`, `price`, `capacity`, `imageUrl`, `imageUrls`, `isArchived`, `latitude`, `longitude`, `rules`, `blockedDates`, `averageRating`, `reviewCount`
  - `spaces/{spaceId}/booked_days/{YYYY-MM-DD}`: `bookingId`, `renterId`
  - `bookings/{bookingId}`: `id`, `spaceId`, `spaceTitle`, `renterId`, `renterName`, `ownerId`, `startDate`, `endDate`, `totalPrice`, `status`, `note`, `createdAt`
  - `reviews/{bookingId}_{reviewerId}`: `id`, `bookingId`, `spaceId`, `reviewerId`, `targetUserId`, `rating`, `comment`, `createdAt`
- **Firebase Storage:** `FirebaseService._uploadImage()` uploads bytes to `spaces/{spaceId}/...` or `profiles/{userId}/...`. If Storage throws `object-not-found` and image bytes are `<= 300 KB`, it automatically falls back to a `data:image/jpeg;base64,...` string stored in Firestore.

## 8. Local Database — Drift and SQLite

- **SQLite** is an embedded relational database stored on the device. **Drift** (`drift` + `drift_flutter` + `drift_dev`) generates type-safe Dart query code (`local_database.g.dart`) from a Dart table definition.
- **Table (`CachedSpaces` in `lib/data/local_database.dart`):** Stores `id` (PK), `ownerId`, `title`, `description`, `category`, `city`, `price`, `capacity`, `imageUrl`, `isArchived`.
- **Queries:**
  - `getCachedSpaces()`: `(select(cachedSpaces)..where((t) => t.isArchived.equals(false))).get()`
  - `replaceSpaces(spaces)`: Runs a transaction that deletes old rows and batch-inserts the latest spaces.

## 9. Local and Cloud Data Flow & Proposal Comparison

- **Works Offline:** Browsing, searching, and category-filtering previously cached spaces in `ExploreScreen` (via `SpaceShareRepository.loadSpaces()`).
- **Requires Internet:** Login/signup, creating/editing listings, submitting bookings (`connectivity_plus` blocks offline requests), updating booking status, and submitting reviews.
- **Proposal Features Implemented vs. Missing/Different:**
  - ✅ Clean 3-layer separation, unified room/venue booking, offline listing cache + search/filter, Trust Score & reviews, maps & blocked dates, double-booking transaction locks, local notifications, unit tests.
  - ⚠️ **Differences/Not Implemented:** Phone OTP login, `shared_preferences` persistent session on restart, weekly recurring availability rules (`AVAILABILITY_RULES` — replaced by specific `blockedDates`), offline `SYNC_QUEUE` outbox table (create/edit listing requires online), and `CachedSpaces` omits `latitude`/`longitude`/`address`/`contactPhone`/`ownerName`/`averageRating` when offline.

---

# PART 7 — BOOKING SYSTEM AND STATE MACHINE

## 10. Complete Booking Workflow & 11. Booking State Machine

1. **States (`BookingStatus` enum in `models.dart`):** `pending` (called *Requested* in proposal), `approved`, `confirmed`, `completed`, `rejected`, `cancelled`.
2. **Requesting:** Renter opens `BookingScreen` → unavailable dates (`blockedDates` + `booked_days`) are disabled in `showDatePicker` → `Connectivity().checkConnectivity()` verifies internet → `FirebaseService.createBookingWithOverlapCheck()` runs a Firestore transaction checking & locking each `YYYY-MM-DD` doc under `spaces/{id}/booked_days/` and writing `bookings/{id}`.
3. **Owner Actions (`BookingsScreen`):**
   - `pending` → **Approve** (`approved`) or **Reject** (`rejected` + `releaseBookingDates`).
   - `approved` → **Mark paid & confirm** (`confirmed`) or **Cancel** (`cancelled` + `releaseBookingDates`).
   - `confirmed` → **Mark completed** (`completed`).
4. **Renter Actions:** Can **Cancel booking** (`cancelled` + `releaseBookingDates`) while `pending` or `approved`.
5. **Reviews:** When `status` is `confirmed` or `completed` (`BookingLogic.canReview`), **Leave review** opens a 1–5 star dialog calling `FirebaseService.submitReview()`.

---

# PART 8 — MAPS, NATIVE LAUNCHER, CONNECTIVITY & NOTIFICATIONS

## 12. Maps, Location, Connectivity & Notifications

- **Maps (`SpaceMap` + `flutter_map`):** Uses OpenStreetMap tiles (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) with `userAgentPackageName: 'com.ahsan.spaceshare'`. `ManageListingScreen` lets owners tap to pin or use GPS via `Geolocator.getCurrentPosition()` (after checking `isLocationServiceEnabled` and permissions). `ExploreScreen` plots price pins (`PKR ...`) and `SpaceDetailsScreen` plots the space pin plus an **Open in Google Maps** button. *(Note: `google_maps_flutter` was replaced by `flutter_map` to avoid paid Google Cloud billing requirements for map tiles.)*
- **Native Launcher:** `ExternalLauncher` uses `MethodChannel('com.ahsan.spaceshare/launcher')` implemented in `MainActivity.kt` to open `whatsapp://send?...` and `https://www.google.com/maps/...` directly.
- **Connectivity & Notifications:** `connectivity_plus` guards `BookingScreen.submit()`. `NotificationService` initializes `flutter_local_notifications` in `main.dart` and triggers alerts on booking creation and status updates.

---

# PART 9 — HOW EVERYTHING CONNECTS

## 13. Complete Application Data Flow (Scenarios A–F)

- **Scenario A (Login):** `AuthScreen.submit()` → `FirebaseService.signIn()` → `FirebaseService.getUser(uid)` → `currentUserProvider` updated → `HomeScreen` builds role tabs.
- **Scenario B (Create Listing):** `ManageListingScreen.save()` → validates fields & phone → `FirebaseService.uploadSpaceImages()` → `FirebaseService.saveSpace()` → invalidates `spacesProvider` & `ownerSpacesProvider` → `OwnerDashboardScreen` refreshes.
- **Scenario C (Search Spaces):** `ExploreScreen` watches `spacesProvider` → `SpaceShareRepository.loadSpaces()` → Firestore `getSpaces()` → `LocalDatabase.replaceSpaces()` → `_filterSpaces()` filters by query & category chip.
- **Scenario D (Submit Booking):** `BookingScreen.submit()` → `Connectivity().checkConnectivity()` → `BookingLogic.datesBetween()` & `calculateTotal()` → `FirebaseService.createBookingWithOverlapCheck()` (transaction) → `NotificationService.showBookingAlert()`.
- **Scenario E (Approve Booking):** Owner taps **Approve** in `BookingsScreen` → `_updateStatus()` → `FirebaseService.updateBookingStatus()` → Firestore `snapshots()` stream emits update to both Owner and Renter `BookingsScreen`s in real time.
- **Scenario F (User Goes Offline):** `ExploreScreen` refresh triggers `loadSpaces()` → Firestore throws → `catch (_)` sets `isOfflineModeProvider = true` (banner appears) and returns `LocalDatabase.getCachedSpaces()`. Attempting to submit a booking in `BookingScreen` is blocked by `ConnectivityResult.none`.

---

# PART 10 — CODE UNDERSTANDING AND VIVA PREPARATION

## 14. Important Code Snippets Explained

### 1. `main.dart` — Startup & Dependency Injection
```dart
final database = LocalDatabase();
final repository = SpaceShareRepository(local: database, remote: FirebaseService());
runApp(ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(database),
    repositoryProvider.overrideWithValue(repository),
  ],
  child: const SpaceShareApp(),
));
```
Creates a single SQLite database and repository at launch and injects them into Riverpod's `ProviderScope` so the entire widget tree shares them.

### 2. `repository.dart` — Online-First with Offline Fallback
```dart
try {
  final online = await remote.getSpaces();
  onOfflineChanged?.call(false);
  await local.replaceSpaces(...);
  return online;
} catch (_) {
  onOfflineChanged?.call(true);
  final cached = await local.getCachedSpaces();
  return cached.map((s) => Space(...)).toList();
}
```
Tries Firestore first, refreshes SQLite on success, and transparently falls back to SQLite if offline.

### 3. `firebase_service.dart` — Atomic Double-Booking Lock
```dart
await _db.runTransaction((tx) async {
  for (final key in dateKeys) {
    final lockRef = spaceRef.collection('booked_days').doc(key);
    if ((await tx.get(lockRef)).exists) {
      throw Exception('Selected dates overlap with an existing booking ($key).');
    }
  }
  for (final key in dateKeys) {
    tx.set(spaceRef.collection('booked_days').doc(key), {'bookingId': booking.id, 'renterId': booking.renterId});
  }
  tx.set(bookingRef, booking.toMap());
});
```
Reads all requested day-lock documents first; if any exists, the transaction aborts with zero partial writes.

---

## 15. 55 Viva Questions and Answers

### 1. Project Overview (Q1–Q5)
1. **What is SpaceShare?** A Flutter room and venue rental app for local short stays and events with offline browsing and double-booking prevention.
2. **Who are the two user roles?** `renter` (browses and books spaces) and `owner` (lists spaces and manages booking requests).
3. **Why are Renter and Owner accounts separate?** So each account keeps one clear role chosen at sign-up, preventing owners from booking their own listings.
4. **How is payment handled?** Cash on arrival; the owner confirms payment by tapping **Mark paid & confirm** in `BookingsScreen`.
5. **What platforms does SpaceShare target?** Android (primary, configured with Firebase + native launcher) and Web.

### 2. Flutter and Dart (Q6–Q11)
6. **What is the difference between `StatelessWidget` and `StatefulWidget`?** `StatelessWidget` (`SpaceDetailsScreen`) has no mutable internal state; `StatefulWidget` (`BookingScreen`) holds mutable state (`State` object) that updates via `setState()`.
7. **Why do we use `initState()` and `dispose()`?** `initState()` initializes controllers or loads initial data (`_loadBookedDates()`), while `dispose()` frees `TextEditingController`s and `MapController`s to avoid memory leaks.
8. **What is `BuildContext`?** A handle to a widget's location in the widget tree, used for `Theme.of(context)`, `Navigator.push(context, ...)`, and `ScaffoldMessenger.of(context)`.
9. **What is the difference between `final` and `const`?** `final` is assigned once at runtime; `const` is fixed at compile time.
10. **What is `async` / `await`?** `async` marks a function returning a `Future`, and `await` pauses that function until the `Future` finishes without blocking the UI thread.
11. **Why use `StreamBuilder` instead of `FutureBuilder` on `BookingsScreen`?** `FutureBuilder` runs once (used for `getBookedDates`), whereas `StreamBuilder` listens continuously to Firestore `snapshots()` for real-time status updates.

### 3. Project Architecture (Q12–Q16)
12. **What architecture does SpaceShare use?** A 3-layer Clean Architecture (`domain`, `data`, `screens`/`core`) with Riverpod state management.
13. **Why is `lib/domain/` pure Dart?** Keeping `models.dart` and `booking_logic.dart` free of Flutter and Firebase imports makes business rules fast and easy to unit-test.
14. **What is Dependency Injection in `main.dart`?** Creating `LocalDatabase` and `SpaceShareRepository` once in `main()` and injecting them via `ProviderScope(overrides: [...])`.
15. **Do you use abstract repository interfaces?** Not currently — `SpaceShareRepository` is a concrete class, and some screens call `FirebaseService` directly.
16. **Why separate `SpaceMap` and `SpaceImage` into `lib/core/`?** To avoid duplicating map tile setup and base64/network image rendering across multiple screens.

### 4. Riverpod and State Management (Q17–Q22)
17. **What is `ProviderScope`?** The root widget in `main.dart` that stores the state of all Riverpod providers.
18. **What providers exist in `app_providers.dart`?** `Provider` (`databaseProvider`, `repositoryProvider`), `StateProvider` (`currentUserProvider`, `isOfflineModeProvider`), `FutureProvider` (`spacesProvider`), and `FutureProvider.family` (`ownerSpacesProvider`).
19. **What is the difference between `ref.watch()` and `ref.read()`?** `ref.watch()` subscribes and rebuilds the widget on changes (used in `build()`); `ref.read()` reads once without subscribing (used in callbacks).
20. **How does `ManageListingScreen` refresh `ExploreScreen`?** By calling `ref.invalidate(spacesProvider)` and `ref.invalidate(ownerSpacesProvider(user.id))`.
21. **What is `ConsumerWidget` / `ConsumerStatefulWidget`?** Riverpod equivalents of `StatelessWidget` / `StatefulWidget` that provide `WidgetRef ref`.
22. **What happens when `spacesProvider` throws an error?** `spaces.when(...)` in `ExploreScreen` renders the `error:` branch instead of crashing.

### 5. Firebase Authentication (Q23–Q27)
23. **How is Firebase initialized?** `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` in `main.dart`.
24. **How does sign-up work?** `AuthScreen` validates inputs, calls `FirebaseAuth.instance.createUserWithEmailAndPassword`, and writes `AppUser` to Firestore `users/{uid}`.
25. **How do we know which user is logged in?** `FirebaseAuth.instance.currentUser` holds the Firebase Auth user, and `currentUserProvider` holds the `AppUser` profile.
26. **What happens if a Firestore user doc is missing on login?** `AuthScreen` creates a default `AppUser` and saves it via `service.saveUser(profile)` so login doesn't fail.
27. **Is Phone OTP or auto-login on restart implemented?** No — currently only Email/Password login is implemented, and `SpaceShareApp` starts at `AuthScreen`.

### 6. Firestore and SQLite (Q28–Q33)
28. **What Firestore collections are used?** `users`, `spaces` (with subcollection `booked_days`), `bookings`, and `reviews`.
29. **How is `Space.fromMap` safe against missing fields?** It uses null-aware casts (`as String? ?? ''`) and `docId` fallback so missing fields never cause `Null` subtype crashes.
30. **What is Drift?** A type-safe SQLite wrapper for Dart that generates `local_database.g.dart` from the `CachedSpaces` table in `local_database.dart`.
31. **Why use `replaceSpaces()` instead of `saveSpaces()` when syncing?** `replaceSpaces()` clears old SQLite rows inside a transaction before inserting fresh ones, so archived spaces don't stay in the offline cache.
32. **How are listing photos stored?** Uploaded to Firebase Storage (`spaces/{spaceId}/...`), with a compressed base64 fallback (`<= 300 KB`) if Storage isn't provisioned.
33. **How does `SpaceImage` handle both URLs and base64?** It checks `source.startsWith('data:image/')` to use `Image.memory`, otherwise `Image.network`.

### 7. Repository Pattern & Offline Sync (Q34–Q39)
34. **What is the purpose of `SpaceShareRepository`?** It abstracts where `Space` data comes from — trying Firestore first and falling back to Drift SQLite on error.
35. **What happens when the user goes offline?** `loadSpaces()` catches the Firestore error, sets `isOfflineModeProvider = true` (showing the offline banner), and returns SQLite cached spaces.
36. **What works offline?** Browsing, searching, and category-filtering cached spaces in `ExploreScreen`.
37. **What does NOT work offline?** Login/signup, creating/editing listings, submitting bookings, updating booking status, and submitting reviews.
38. **How is offline booking prevented?** `BookingScreen.submit()` checks `Connectivity().checkConnectivity()` and throws an exception if `ConnectivityResult.none`.
39. **Is there an offline outbox `SYNC_QUEUE` implemented?** No — it was in the proposal, but in the current code writes require an active connection.

### 8. Booking State Machine & Logic (Q40–Q46)
40. **Where are booking states defined?** `enum BookingStatus` in `lib/domain/models.dart`.
41. **List all 6 booking states.** `pending`, `approved`, `confirmed`, `completed`, `rejected`, `cancelled`.
42. **How are double bookings prevented?** `FirebaseService.createBookingWithOverlapCheck()` runs a Firestore transaction checking and creating lock docs at `spaces/{spaceId}/booked_days/{YYYY-MM-DD}`.
43. **What happens when a booking is rejected or cancelled?** `BookingsScreen._updateStatus()` updates the status and calls `releaseBookingDates()` to batch-delete the `booked_days` lock docs.
44. **How is total price calculated?** `BookingLogic.calculateTotal()` normalizes both dates to midnight and multiplies `space.price` by the day count (minimum 1 day).
45. **How are unavailable dates displayed?** `BookingLogic.groupDateRanges()` merges consecutive dates into `start → end` red chips in `SpaceDetailsScreen` and `BookingScreen`.
46. **When can users leave a review?** When `BookingLogic.canReview(status)` returns `true` (`confirmed` or `completed`).

### 9. Maps, WhatsApp & Integrations (Q47–Q51)
47. **How are maps implemented?** Via `SpaceMap` (`flutter_map` + `latlong2` + OpenStreetMap tiles) so maps work without a Google Cloud billing key.
48. **How does GPS location pinning work?** `ManageListingScreen._useCurrentLocation()` checks location services & permissions, then calls `Geolocator.getCurrentPosition()` and moves `MapController`.
49. **How does direct WhatsApp chat work?** `ExternalLauncher.openWhatsApp()` formats `03xx...` to `923xx...` and invokes `MethodChannel('com.ahsan.spaceshare/launcher')` in `MainActivity.kt` to open `whatsapp://send?...`.
50. **Why is `isCoreLibraryDesugaringEnabled = true` in `build.gradle.kts`?** `flutter_local_notifications` requires Java 8+ APIs desugared for Android.
51. **How are local notifications triggered?** `NotificationService.showBookingAlert()` fires when a booking is submitted or its status changes.

### 10. Code-Specific Questions (Q52–Q55)
52. **What happens when `main.dart` executes?** Initializes Flutter bindings, Firebase, notifications, `LocalDatabase`, `SpaceShareRepository`, and mounts `ProviderScope` + `SpaceShareApp`.
53. **How does `BookingsScreen` sort bookings newest-first?** By sorting on `(a.createdAt ?? a.startDate)` descending.
54. **How does `submitReview()` prevent duplicate reviews?** It uses deterministic doc IDs (`${booking.id}_${user.id}`) and checks `existingReview.exists` inside a Firestore transaction.
55. **How is `BookingLogic` verified?** Via 9 unit tests in `test/booking_logic_test.dart` and `test/models_and_launcher_test.dart`.
