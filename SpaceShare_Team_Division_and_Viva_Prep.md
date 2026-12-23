# SpaceShare — Team Division & Viva Preparation

| Member | Part | Difficulty | Core Focus |
|---|---|---|---|
| Fahad Ul Hassan | Part 1 | Easy | Startup, Riverpod Setup, Auth, Role Routing, Profile & Admin |
| Fahad Zubair | Part 2 | Medium | Listings CRUD, Offline SQLite Cache, Maps & WhatsApp Launcher |
| Ahsan Ali | Part 3 | Hard | Domain Logic, Booking Engine, Double-Booking Lock, Reviews & Tests |


---

## PART 1 — FAHAD UL HASSAN (Difficulty: Easy)

**Module:** Core Foundation, Authentication, Roles, Profile & Admin Overview

### 1. Assigned Files
- `lib/main.dart`: Initializes Firebase, LocalDatabase, SpaceShareRepository, Riverpod ProviderScope, and SpaceShareApp (Material 3 theme).
- `lib/providers/app_providers.dart`: Defines databaseProvider, repositoryProvider, currentUserProvider, isOfflineModeProvider, spacesProvider, and ownerSpacesProvider.
- `lib/screens/auth_screen.dart`: Handles Login & Sign-Up form validation, Firebase Auth calls, role selection (Renter/Owner), and Firestore user profile sync.
- `lib/screens/home_screen.dart`: Watches currentUserProvider and routes to Renter tabs, Owner tabs, or Admin tabs.
- `lib/screens/profile_screen.dart`: Displays avatar (tap to upload profile photo), name, email, Trust Score, read-only Account type, and Logout.
- `lib/screens/admin_screen.dart`: 3-tab Admin Overview (Listings with archive toggle, Bookings newest-first, Users with Trust Scores).

### 2. What He Must Know & Explain
- How main.dart boots the app: WidgetsFlutterBinding.ensureInitialized() -> Firebase.initializeApp() -> LocalDatabase() & SpaceShareRepository() -> ProviderScope(overrides: [...]).
- How Riverpod works: ProviderScope stores all state; ref.watch() rebuilds UI on changes (used in HomeScreen/ProfileScreen); ref.read() updates state inside button callbacks (used in AuthScreen).
- How Firebase Auth works: createUserWithEmailAndPassword() on sign-up, signInWithEmailAndPassword() on login, and saving/fetching the AppUser doc in Firestore users/{uid}.
- How Role Routing works: Roles (renter, owner, admin) are stored in Firestore users/{uid}.role. Normal users can only sign up as renter or owner (admin is excluded from the sign-up dropdown). HomeScreen builds different bottom-nav tabs per role.
- How Profile Photo upload & Logout work: Tapping the avatar calls uploadProfileImage() + saveUser(), then updates currentUserProvider. Logout signs out of FirebaseAuth, clears currentUserProvider, invalidates ownerSpacesProvider, and resets navigation.

### 3. Expected Viva Questions & Answers
- **Q:** What happens first when the app launches?
  **A:** main.dart runs WidgetsFlutterBinding.ensureInitialized(), initializes Firebase, creates one LocalDatabase and SpaceShareRepository, and injects them into ProviderScope.
- **Q:** What is ProviderScope and why do you override databaseProvider?
  **A:** ProviderScope holds all Riverpod state. Overriding databaseProvider and repositoryProvider in main.dart ensures the entire app shares one SQLite connection.
- **Q:** What is the difference between ref.watch() and ref.read()?
  **A:** ref.watch() subscribes inside build() so the widget rebuilds when state changes; ref.read() reads/modifies state once inside button callbacks like submit().
- **Q:** How does the app know whether to show Renter, Owner, or Admin screens?
  **A:** AuthScreen loads AppUser from Firestore users/{uid} into currentUserProvider. HomeScreen watches currentUserProvider and checks activeUser.role.
- **Q:** Can a normal user sign up as an Admin?
  **A:** No. In AuthScreen, UserRole.values.where((r) => r != UserRole.admin) hides admin from the sign-up dropdown; admin@gmail.com was seeded directly.
- **Q:** What happens if a user's Firestore doc is missing when they log in?
  **A:** AuthScreen automatically creates a default AppUser doc and saves it via service.saveUser(profile) so login never fails.

---

## PART 2 — FAHAD ZUBAIR (Difficulty: Medium)

**Module:** Listings, Offline SQLite Cache, Maps & Native WhatsApp/Maps Launcher

### 1. Assigned Files
- `lib/data/local_database.dart`: Defines Drift SQLite table CachedSpaces and queries getCachedSpaces() and replaceSpaces().
- `lib/data/repository.dart`: SpaceShareRepository.loadSpaces() tries Firestore online, refreshes SQLite via replaceSpaces(), and falls back to SQLite when offline.
- `lib/core/space_image.dart`: SpaceImage widget that renders both network URLs and base64 data URIs (with icon fallback).
- `lib/core/space_map.dart`: Reusable SpaceMap widget wrapping FlutterMap + OpenStreetMap tiles + MarkerLayer.
- `lib/core/external_launcher.dart`: Formats Pakistani numbers (03xx -> 923xx) and launches WhatsApp and Google Maps URLs via MethodChannel.
- `lib/screens/explore_screen.dart`: Renter Explore screen: offline banner, search bar, category chips, responsive listing cards (wide horizontal vs mobile vertical), and Map View toggle.
- `lib/screens/owner_dashboard_screen.dart`: Owner home screen: summary banner, 'Create a new listing' button, and active listings list.
- `lib/screens/manage_listing_screen.dart`: Create/Edit/Archive listing form: mandatory validation, multi-photo picker, blocked dates, and tap-to-pin SpaceMap + Geolocator GPS.

### 2. What He Must Know & Explain
- Repository Pattern & Offline Sync: ExploreScreen watches spacesProvider -> SpaceShareRepository.loadSpaces(). Online: fetches Firestore spaces and runs replaceSpaces() in SQLite. Offline: flips isOfflineModeProvider = true (showing the Offline banner) and reads CachedSpaces from SQLite.
- Why replaceSpaces() instead of saveSpaces(): replaceSpaces() clears old SQLite rows inside a transaction before inserting fresh ones, so archived listings don't linger offline.
- How In-Memory Search & Filtering work: ExploreScreen._filterSpaces() filters loaded spaces by category chip and title/city text — so search & filter work offline too.
- How Maps & GPS work: SpaceMap uses OpenStreetMap (flutter_map) so no paid Google Cloud billing key is needed. ManageListingScreen uses Geolocator.getCurrentPosition() to center the pin on the owner's GPS.
- How WhatsApp & Image Upload work: ExternalLauncher normalizes 03xx to 923xx and sends the URL over MethodChannel. ManageListingScreen uploads multiple photos via uploadSpaceImages() (with base64 fallback if Storage isn't provisioned) and invalidates spacesProvider & ownerSpacesProvider on save.

### 3. Expected Viva Questions & Answers
- **Q:** What is Drift and why do you use SQLite alongside Firestore?
  **A:** SQLite is an on-device relational database and Drift generates type-safe Dart queries for it. We cache spaces locally so renters can browse, search, and filter even without internet.
- **Q:** How does ExploreScreen know the app is offline?
  **A:** When remote.getSpaces() throws an error in SpaceShareRepository.loadSpaces(), it invokes onOfflineChanged(true), setting isOfflineModeProvider = true and displaying the Offline MaterialBanner.
- **Q:** Why did you use OpenStreetMap (flutter_map) instead of Google Maps SDK tiles?
  **A:** flutter_map renders live tiles without requiring a Google Cloud billing account, while ExternalLauncher still opens Google Maps for directions.
- **Q:** How does the 'Contact owner on WhatsApp' button work?
  **A:** ExternalLauncher converts 03xx... to 923xx... and sends 'whatsapp://send?phone=...' over MethodChannel('com.ahsan.spaceshare/launcher') to open WhatsApp.
- **Q:** How do newly created listings appear immediately on Explore and Dashboard?
  **A:** ManageListingScreen calls ref.invalidate(spacesProvider) and ref.invalidate(ownerSpacesProvider(user.id)) right after saving.
- **Q:** What validation is enforced when creating a listing?
  **A:** At least 1 photo, non-empty title, description, city, street address, 10+ digit contact number, positive price per day, and capacity >= 1.

---

## PART 3 — AHSAN ALI (Difficulty: Hard)

**Module:** Domain Logic, Booking Engine, Double-Booking Lock, Reviews & Unit Tests

### 1. Assigned Files
- `lib/domain/models.dart`: Pure Dart models (AppUser, Space, Booking, Review) and enums (UserRole, BookingStatus) with null-safe fromMap()/toMap().
- `lib/domain/booking_logic.dart`: Pure Dart rules: overlaps(), calculateTotal(), datesBetween(), groupDateRanges(), canReview(), calculateTrustScore().
- `lib/data/firebase_service.dart`: FirebaseAuth/Firestore/Storage service: createBookingRequest(), approveBookingWithLock(), releaseBookingDates(), submitReview().
- `lib/screens/space_details_screen.dart`: Swipeable photo carousel + tap-to-zoom, live host Trust Score card, WhatsApp card, red grouped unavailable date ranges, SpaceMap, and sticky bottom bar.
- `lib/screens/booking_screen.dart`: Disables booked/blocked dates in showDatePicker, checks connectivity_plus, calculates total, and submits pending request.
- `lib/screens/bookings_screen.dart`: Real-time StreamBuilder sorted newest-first, status badges, Approve/Reject/Confirm/Complete/Cancel buttons, and 1-5 star review dialog.

### 2. What He Must Know & Explain
- Clean Architecture Domain Layer: lib/domain/ has ZERO Flutter or Firebase imports so all pricing, date-range, and Trust Score rules stay completely independent of UI and database.
- Double-Booking Prevention (Lock on Approve): Renters submit pending requests via createBookingRequest() (so multiple renters can request the same open dates). When the owner taps Approve, approveBookingWithLock() runs an atomic Firestore transaction checking spaces/{id}/booked_days/{YYYY-MM-DD}; if free, it locks every day and sets status = approved.
- Releasing Locks: If an already-approved booking is cancelled, releaseBookingDates() batch-deletes the booked_days lock documents so those dates become available again.
- Booking State Machine: pending -> approved -> confirmed (Mark paid & confirm, cash on arrival) -> completed (or rejected / cancelled).
- Mutual Reviews & Trust Score: Reviews unlock at confirmed or completed (BookingLogic.canReview). submitReview() uses deterministic ID '{bookingId}_{userId}' inside a transaction to block duplicate reviews, update the target user's trustScore (0-100), and recalculate the space's averageRating and reviewCount.
- Unavailable Date Grouping: BookingLogic.groupDateRanges() merges consecutive dates into red 'start -> end' chips in SpaceDetailsScreen and BookingScreen.

### 3. Expected Viva Questions & Answers
- **Q:** How do you prevent double bookings without blocking multiple pending requests?
  **A:** Pending requests only check that the dates aren't already locked, without writing locks. When the owner taps Approve, approveBookingWithLock() runs an atomic Firestore transaction that checks and creates spaces/{id}/booked_days/{YYYY-MM-DD} lock docs.
- **Q:** What happens if a renter tries to book while offline?
  **A:** BookingScreen.submit() checks Connectivity().checkConnectivity() and throws an error if ConnectivityResult.none.
- **Q:** Why do you use StreamBuilder in BookingsScreen instead of FutureBuilder?
  **A:** FutureBuilder runs once (good for getBookedDates on Details), whereas StreamBuilder listens continuously to Firestore .snapshots() so status changes appear in real time.
- **Q:** How is total booking price calculated?
  **A:** BookingLogic.calculateTotal() strips hours/minutes (DateTime(y, m, d)) and multiplies space.price by the day difference (minimum 1 day).
- **Q:** How do you prevent a user from submitting duplicate reviews?
  **A:** submitReview() uses a deterministic document ID '{bookingId}_{reviewerId}' and checks existingReview.exists inside the Firestore transaction.
- **Q:** Why are lib/domain/ files pure Dart?
  **A:** Keeping models.dart and booking_logic.dart free of Flutter/Firebase imports keeps business rules clean, reusable, and easy to test independently.