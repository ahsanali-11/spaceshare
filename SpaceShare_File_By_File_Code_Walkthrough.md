# SpaceShare — File-by-File Code Explanation Guide

Focused snippets and step-by-step explanations of how every file works and connects.


---

## 1. lib/main.dart — How the App Starts

**Why this file exists:** Every Flutter app starts at main(). This file boots Firebase, SQLite, and notifications, then wires them into Riverpod.

**How it connects:** Depends on firebase_options.dart, local_database.dart, repository.dart, notification_service.dart, app_providers.dart, and app.dart.

### Step A: Engine & Services Startup (`lib/main.dart` L13-L19)

```dart
Future<void> main() async {
  // make sure flutter bindings are ready before starting firebase or sqlite
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
```

- WidgetsFlutterBinding.ensureInitialized(): Flutter's UI engine must be linked to Android/Web platform channels before any async plugin (like Firebase or SQLite) can run.
- await Firebase.initializeApp(...): Reads Android/Web keys from DefaultFirebaseOptions.currentPlatform (in firebase_options.dart) and opens the connection to Firebase project spaceshare-5d11e.
- await NotificationService.init(): Registers the Android notification icon (@mipmap/ic_launcher) once so booking alerts work later.

### Step B: Dependency Injection via ProviderScope (`lib/main.dart` L21-L35)

```dart

  // set up local sqlite db and repository once at startup
  final database = LocalDatabase();
  final repository = SpaceShareRepository(
    local: database,
    remote: FirebaseService(),
  );

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        repositoryProvider.overrideWithValue(repository),
      ],
      child: const SpaceShareApp(),
```

- database = LocalDatabase() opens the single Drift SQLite database file ('spaceshare_local') on the device.
- repository = SpaceShareRepository(local: database, remote: FirebaseService()) pairs the local SQLite DB with the remote Firebase client.
- ProviderScope(overrides: [...]) injects those two live objects into databaseProvider and repositoryProvider so every screen shares the exact same instance instead of creating new DB connections.


---

## 2. lib/core/app.dart — Theme & First Screen

**Why this file exists:** Separates app-wide visual styling and routing from startup logic in main.dart.

**How it connects:** Mounted by main.dart; sets AuthScreen as the very first screen.

### SpaceShareApp & Material 3 Theme (`lib/core/app.dart` L5-L29)

```dart
class SpaceShareApp extends StatelessWidget {
  const SpaceShareApp({super.key});

  static const navy = Color(0xFF12345A);
  static const teal = Color(0xFF159D98);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpaceShare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          centerTitle: false,
        ),
      ),
      home: const AuthScreen(),
    );
  }
}
```

- static const navy / teal: Defines the brand palette (#12345A and #159D98) used across buttons and icons.
- ColorScheme.fromSeed(seedColor: navy): Automatically generates matching Material 3 surface, primary, and container colors.
- home: const AuthScreen(): Every app launch opens AuthScreen first (no auto-login persistence is implemented).


---

## 3. lib/core/external_launcher.dart — WhatsApp & Maps Bridge

**Why this file exists:** Flutter cannot open native Android apps like WhatsApp directly without a plugin or a MethodChannel.

**How it connects:** Calls MainActivity.kt on Android; used by SpaceDetailsScreen and ManageListingScreen.

### Phone Normalization for WhatsApp (`lib/core/external_launcher.dart` L8-L17)

```dart
  // convert local pakistani numbers like 03xx... into 923xx... for whatsapp
  static String normalizePhoneForWhatsApp(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = '92${digits.substring(1)}';
    }
    return digits;
  }
```

- RegExp(r'[^0-9]') strips spaces, dashes, and '+' signs from user input like '0300-1234567'.
- If the number starts with '00', it removes '00'. If it is an 11-digit Pakistani mobile number starting with '0' (e.g. 03440859520), it replaces the leading '0' with '92' -> '923440859520' because WhatsApp requires country codes.

### Launching WhatsApp / Google Maps (`lib/core/external_launcher.dart` L32-L65)

```dart
      return;
    }
    final textParam = message != null && message.isNotEmpty
        ? '&text=${Uri.encodeComponent(message)}'
        : '';
    final appUri = 'whatsapp://send?phone=$normalized$textParam';
    final webUri = 'https://wa.me/$normalized'
        '${message != null && message.isNotEmpty ? '?text=${Uri.encodeComponent(message)}' : ''}';

    if (!kIsWeb) {
      try {
        await _channel.invokeMethod('openUrl', {'url': appUri});
        return;
      } catch (_) {
        // Fallback to wa.me if WhatsApp app scheme isn't available.
      }
    }
    await _launch(context, webUri, fallbackCopy: phone);
  }

  // launch external google maps app at the pinned coordinates
  static Future<void> openGoogleMaps(
    BuildContext context,
    double lat,
    double lng,
  ) async {
    final url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    await _launch(context, url, fallbackCopy: '$lat, $lng');
  }

  static Future<void> _launch(
    BuildContext context,
    String url, {
    required String fallbackCopy,
```

- openWhatsApp() builds 'whatsapp://send?phone=92...&text=...' with a pre-filled listing message and sends it over MethodChannel('com.ahsan.spaceshare/launcher').
- If the native app scheme fails (e.g. on Web or if WhatsApp isn't installed), it falls back to _launch() with 'https://wa.me/...' or copies the link to the clipboard and shows a SnackBar.


---

## 4. lib/core/space_image.dart — Rendering Cloud & Base64 Images

**Why this file exists:** Images can come from Firebase Storage URLs, Unsplash URLs, or base64 strings (when Storage isn't provisioned). One widget handles all three.

**How it connects:** Used by ExploreScreen, SpaceDetailsScreen, ManageListingScreen, OwnerDashboardScreen, and ProfileScreen.

### Smart Image Decoder (`lib/core/space_image.dart` L21-L46)

```dart

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image/')) {
      final commaIndex = source.indexOf(',');
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(source.substring(commaIndex + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _fallback(),
          );
        } catch (_) {
          return _fallback();
        }
      }
    }

    if (source.isNotEmpty) {
      return Image.network(
        source,
        width: width,
        height: height,
```

- Checks source.startsWith('data:image/'): if true, finds the comma separating the MIME header from the base64 data, decodes it with base64Decode(), and displays Image.memory().
- Otherwise, if source is non-empty, displays Image.network(source) with errorBuilder pointing to _fallback().
- _fallback() renders a light blue-grey box with the home_work icon so broken or missing URLs never crash the layout.


---

## 5. lib/core/space_map.dart — Shared OpenStreetMap Widget

**Why this file exists:** Avoids repeating the FlutterMap + TileLayer + MarkerLayer setup across 3 different screens.

**How it connects:** Used by ExploreScreen, SpaceDetailsScreen, and ManageListingScreen.

### SpaceMap Configuration (`lib/core/space_map.dart` L21-L36)

```dart

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        onTap: onTap == null ? null : (_, point) => onTap!(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ahsan.spaceshare',
        ),
        MarkerLayer(markers: markers),
```

- MapOptions sets initialCenter, initialZoom, and optional onTap (only enabled in ManageListingScreen where the owner taps to move the pin).
- TileLayer fetches free map tiles from 'https://tile.openstreetmap.org/{z}/{x}/{y}.png' with userAgentPackageName 'com.ahsan.spaceshare' (required by OSM).
- MarkerLayer renders whatever List<Marker> the parent screen passes in (a red pin or price-tag badges).


---

## 6. lib/domain/models.dart — Data Models & JSON Serialization

**Why this file exists:** Firestore returns untyped Map<String, dynamic> JSON. Models convert that raw map into strongly typed Dart objects with safe defaults.

**How it connects:** Pure Dart (no Flutter/Firebase imports). Used by every layer of the app.

### AppUser & copyWith() (`lib/domain/models.dart` L12-L41)

```dart
// user profile entity stored in firestore under users/{uid}
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.trustScore = 50,
    this.photoUrl = '',
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final int trustScore;
  final String photoUrl;

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    int? trustScore,
    String? photoUrl,
  }) =>
      AppUser(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
```

- Defines immutable final fields (id, name, email, role, trustScore, photoUrl).
- copyWith() creates a modified copy of AppUser without mutating the original object — essential for Riverpod StateProvider updates when uploading a profile photo.
- fromMap(map, {docId}) uses 'as String? ?? ...' and 'as num? ?? 50' so missing or null Firestore fields never cause TypeError crashes.

### Space.resolvedCoordinates & allImages (`lib/domain/models.dart` L92-L118)

```dart
  final String ownerId;
  final String title;
  final String description;
  final String category; // room or venue
  final String city;
  final double price;
  final int capacity;
  final String imageUrl;
  final List<String> imageUrls;
  final bool isArchived;
  final double? latitude;
  final double? longitude;
  final String rules;
  final List<String> blockedDates;
  final String address;
  final String contactPhone;
  final String ownerName;
  final double averageRating;
  final int reviewCount;

  /// Returns all non-empty image URLs/URIs for this listing.
  List<String> get allImages {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl.isNotEmpty) return [imageUrl];
    return const [];
  }

```

- allImages returns imageUrls if non-empty, otherwise wraps single imageUrl in a list, keeping backward compatibility with older listings.
- resolvedCoordinates returns (lat, lng) if saved; otherwise matches city.toLowerCase() against Lahore, Karachi, Rawalpindi, Peshawar, or Islamabad defaults so maps always have a valid center.


---

## 7. lib/domain/booking_logic.dart — Business Rules

**Why this file exists:** Keeps all pricing, date math, and Trust Score formulas in one pure-Dart class so they can be unit-tested in milliseconds.

**How it connects:** Used by FirebaseService, BookingScreen, BookingsScreen, SpaceDetailsScreen, and booking_logic_test.dart.

### Price & Date Key Generation (`lib/domain/booking_logic.dart` L13-L30)

```dart

  // multiply daily price by number of days (minimum 1 day)
  static double calculateTotal(Space space, DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final units = endDay.difference(startDay).inDays;
    return space.price * (units < 1 ? 1 : units);
  }

  // turn a start/end range into daily yyyy-mm-dd keys for firestore locks
  static List<String> datesBetween(DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final days = endDay.difference(startDay).inDays;
    final count = days < 1 ? 1 : days;
    return List.generate(count, (i) {
      final d = startDay.add(Duration(days: i));
      return formatDateKey(d);
```

- calculateTotal() strips hours/minutes from start and end (DateTime(y, m, d)) so booking 10:00 AM today to 8:00 AM tomorrow counts as 1 full day, never 0.
- datesBetween() generates a list of 'YYYY-MM-DD' strings for every day in [start, end). These strings become document IDs in Firestore's booked_days subcollection.

### groupDateRanges() & Trust Score (`lib/domain/booking_logic.dart` L39-L82)

```dart

  // merge consecutive booked dates into clean start -> end ranges
  static List<String> groupDateRanges(Iterable<String> dateKeys) {
    final dates = dateKeys
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort();
    if (dates.isEmpty) return const [];

    final ranges = <String>[];
    var rangeStart = dates.first;
    var rangeEnd = dates.first;

    for (var i = 1; i < dates.length; i++) {
      final current = dates[i];
      if (current.difference(rangeEnd).inDays == 1) {
        rangeEnd = current;
      } else {
        ranges.add(_formatRange(rangeStart, rangeEnd));
        rangeStart = current;
        rangeEnd = current;
      }
    }
    ranges.add(_formatRange(rangeStart, rangeEnd));
    return ranges;
  }

  static String _formatRange(DateTime start, DateTime end) {
    final s = formatDateKey(start);
    if (start == end) return s;
    return '$s → ${formatDateKey(end)}';
  }

  static bool canReview(BookingStatus status) =>
      status == BookingStatus.confirmed || status == BookingStatus.completed;

  // adjust user trust score (0-100) from a 1 to 5 star rating
  static int calculateTrustScore(int currentScore, int rating) {
    final delta = (rating - 3) * 4; // 5★: +8, 4★: +4, 3★: 0, 2★: -4, 1★: -8
    return (currentScore + delta).clamp(0, 100);
  }
```

- groupDateRanges() parses date strings, sorts unique days, and merges consecutive days (difference == 1 day) into 'start -> end' chips so a 4-day booking appears as 1 chip instead of 4.
- canReview() returns true when status is confirmed or completed.
- calculateTrustScore() shifts score by (rating - 3) * 4 (5 stars = +8, 1 star = -8) and calls .clamp(0, 100) so scores never go below 0 or above 100.


---

## 8. lib/data/firebase_service.dart — Cloud Auth, Firestore & Storage

**Why this file exists:** Single gateway for all Firebase calls so screens don't mix raw Firestore queries with UI code.

**How it connects:** Used by SpaceShareRepository, AuthScreen, ManageListingScreen, BookingScreen, BookingsScreen, SpaceDetailsScreen, ProfileScreen.

### Image Upload with Base64 Fallback (`lib/data/firebase_service.dart` L42-L55)

```dart
    } on FirebaseException catch (e) {
      // fallback if firebase storage bucket is not provisioned yet
      if (e.code == 'object-not-found' && bytes.lengthInBytes <= 300 * 1024) {
        return 'data:image/jpeg;base64,${base64Encode(bytes)}';
      }
      rethrow;
    }
  }

  Future<String> uploadProfileImage(String userId, XFile file) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return _uploadImage('profiles/$userId/$stamp.jpg', file);
  }

```

- _uploadImage() reads image bytes and tries uploading to Firebase Storage at path.
- If Storage is not provisioned yet (FirebaseException code == 'object-not-found') and the compressed image is <= 300 KB, it encodes the bytes as a 'data:image/jpeg;base64,...' string so listings still save cleanly.

### Double-Booking Prevention Transaction (`lib/data/firebase_service.dart` L111-L134)

```dart
  }

  // create booking inside a transaction and lock each day to stop double bookings
  Future<void> createBookingWithOverlapCheck(Booking booking) async {
    final dateKeys = BookingLogic.datesBetween(booking.startDate, booking.endDate);
    final spaceRef = _db.collection('spaces').doc(booking.spaceId);
    final bookingRef = _db.collection('bookings').doc(booking.id);

    await _db.runTransaction((tx) async {
      for (final key in dateKeys) {
        final lockRef = spaceRef.collection('booked_days').doc(key);
        final lockSnap = await tx.get(lockRef);
        if (lockSnap.exists) {
          throw Exception('Selected dates overlap with an existing booking ($key).');
        }
      }
      for (final key in dateKeys) {
        final lockRef = spaceRef.collection('booked_days').doc(key);
        tx.set(lockRef, {
          'bookingId': booking.id,
          'renterId': booking.renterId,
        });
      }
      tx.set(bookingRef, booking.toMap());
```

- Converts booking dates into YYYY-MM-DD lock keys via BookingLogic.datesBetween().
- Inside _db.runTransaction(), it FIRST reads every spaces/{spaceId}/booked_days/{key} document. If ANY exists, it throws an Exception and aborts.
- Only if ALL days are free does it write the lock documents and the booking document atomically — guaranteeing two users can never book the same date simultaneously.

### Atomic Review & Rating Update (`lib/data/firebase_service.dart` L164-L198)

```dart
  Future<void> updateBookingStatus(String bookingId, BookingStatus status) =>
      _db.collection('bookings').doc(bookingId).update({'status': status.name});

  // save review and update both the target user's trust score and space rating
  Future<void> submitReview(Review review) async {
    final reviewRef = _db.collection('reviews').doc(review.id);
    final userRef = _db.collection('users').doc(review.targetUserId);
    final spaceRef = _db.collection('spaces').doc(review.spaceId);

    await _db.runTransaction((tx) async {
      final existingReview = await tx.get(reviewRef);
      if (existingReview.exists) {
        throw Exception('You have already reviewed this booking.');
      }
      final userSnap = await tx.get(userRef);
      final spaceSnap = await tx.get(spaceRef);

      final currentScore =
          (userSnap.data()?['trustScore'] as num? ?? 50).toInt();
      final nextScore =
          BookingLogic.calculateTrustScore(currentScore, review.rating);

      tx.set(reviewRef, review.toMap());
      if (userSnap.exists) {
        tx.update(userRef, {'trustScore': nextScore});
      }
      if (spaceSnap.exists) {
        final data = spaceSnap.data()!;
        final oldCount = (data['reviewCount'] as num? ?? 0).toInt();
        final oldAvg = (data['averageRating'] as num? ?? 0).toDouble();
        final newCount = oldCount + 1;
        final newAvg = ((oldAvg * oldCount) + review.rating) / newCount;
        tx.update(spaceRef, {
          'reviewCount': newCount,
          'averageRating': double.parse(newAvg.toStringAsFixed(2)),
```

- submitReview() runs a transaction using deterministic review ID '{bookingId}_{reviewerId}'.
- If existingReview.exists is true, it aborts ('already reviewed'). Otherwise it writes the review, updates the target user's trustScore, and recalculates the space's averageRating and reviewCount in one atomic commit.


---

## 9. lib/data/local_database.dart — Drift SQLite Cache

**Why this file exists:** Allows renters to browse, search, and filter listings even when offline.

**How it connects:** Instantiated in main.dart; used by SpaceShareRepository.

### CachedSpaces Table & replaceSpaces() (`lib/data/local_database.dart` L24-L59)

```dart
@DriftDatabase(tables: [CachedSpaces])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase()
      : super(driftDatabase(
          name: 'spaceshare_local',
          web: kIsWeb
              ? DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.js'),
                )
              : null,
        ));

  @override
  int get schemaVersion => 1;

  Future<List<CachedSpace>> getCachedSpaces() =>
      (select(cachedSpaces)..where((t) => t.isArchived.equals(false))).get();

  Future<void> saveSpaces(List<CachedSpacesCompanion> spaces) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(cachedSpaces, spaces);
    });
  }

// replace the whole cache in a transaction so deleted/archived spaces are removed
  Future<void> replaceSpaces(List<CachedSpacesCompanion> spaces) async {
    await transaction(() async {
      await delete(cachedSpaces).go();
      if (spaces.isNotEmpty) {
        await batch((batch) {
          batch.insertAll(cachedSpaces, spaces);
        });
      }
    });
  }
```

- CachedSpaces defines 10 SQLite columns (id, ownerId, title, description, category, city, price, capacity, imageUrl, isArchived).
- getCachedSpaces() runs a type-safe Drift SELECT where isArchived == false.
- replaceSpaces() wraps delete(cachedSpaces).go() and batch.insertAll() in a SQLite transaction so archived or deleted spaces are removed from offline storage.


---

## 10. lib/data/repository.dart — Online-First Sync Logic

**Why this file exists:** Implements the Repository Pattern for Space listings: UI asks for spaces without caring whether they come from Firestore or SQLite.

**How it connects:** Reads from FirebaseService and LocalDatabase; called by spacesProvider.

### loadSpaces() Online/Offline Flow (`lib/data/repository.dart` L15-L41)

```dart
    void Function(bool isOffline)? onOfflineChanged,
  }) async {
    try {
      final online = await remote.getSpaces();
      onOfflineChanged?.call(false);
      // clear old cache so archived listings don't stay visible offline
      await local.replaceSpaces(online.map((s) => CachedSpacesCompanion.insert(
        id: s.id,
        ownerId: s.ownerId,
        title: s.title,
        description: s.description,
        category: s.category,
        city: s.city,
        price: s.price,
        capacity: s.capacity,
        imageUrl: drift.Value(s.imageUrl),
        isArchived: drift.Value(s.isArchived),
      )).toList());
      return online;
    } catch (_) {
      onOfflineChanged?.call(true);
      final cached = await local.getCachedSpaces();
      return cached.map((s) => Space(
        id: s.id, ownerId: s.ownerId, title: s.title,
        description: s.description, category: s.category,
        city: s.city, price: s.price, capacity: s.capacity,
        imageUrl: s.imageUrl, isArchived: s.isArchived,
```

- Calls remote.getSpaces(). If it succeeds, notifies onOfflineChanged(false), updates SQLite via local.replaceSpaces(), and returns the fresh list.
- If Firestore throws (no internet), the catch (_) block notifies onOfflineChanged(true) (triggering the Offline banner) and returns local.getCachedSpaces() mapped back to domain Space objects.


---

## 11. lib/data/notification_service.dart — Local Alerts

**Why this file exists:** Gives instant Android system notifications when a booking is sent or updated.

**How it connects:** Initialized in main.dart; called by BookingScreen and BookingsScreen.

### init() & showBookingAlert() (`lib/data/notification_service.dart` L8-L37)

```dart
  // set up local android notifications once on app launch
  static Future<void> init() async {
    if (kIsWeb || _initialized) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _initialized = true;
    } catch (_) {
      // Non-fatal: notifications are optional on devices without permissions.
    }
  }

  // show a local notification for booking updates
  static Future<void> showBookingAlert(String title, String body) async {
    if (kIsWeb || !_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'spaceshare_bookings',
          'Booking Updates',
          channelDescription: 'Alerts for SpaceShare booking requests and updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
```

- Skips execution on Web (kIsWeb) because Android notification channels don't apply in browsers.
- Uses a non-fatal try/catch so missing notification permissions never crash booking flows.


---

## 12. lib/providers/app_providers.dart — Riverpod State Hub

**Why this file exists:** Holds shared app state (logged-in user, offline flag, spaces lists) so multiple screens stay in sync automatically.

**How it connects:** Bridges Data Layer to Presentation Layer.

### All 6 Providers Explained (`lib/providers/app_providers.dart` L6-L27)

```dart

// overridden at startup in main.dart with the initialized sqlite and repo instances
final databaseProvider = Provider<LocalDatabase>((ref) =>
    throw UnimplementedError('Database not initialized'));

final repositoryProvider = Provider<SpaceShareRepository>((ref) =>
    throw UnimplementedError('Repository not initialized'));

// holds the currently signed-in user profile and offline flag
final currentUserProvider = StateProvider<AppUser?>((ref) => null);

final isOfflineModeProvider = StateProvider<bool>((ref) => false);

// loads all active spaces (online first, sqlite fallback when offline)
final spacesProvider = FutureProvider<List<Space>>((ref) async {
  return ref.watch(repositoryProvider).loadSpaces(
    onOfflineChanged: (offline) {
      ref.read(isOfflineModeProvider.notifier).state = offline;
    },
  );
});

```

- databaseProvider & repositoryProvider: throw UnimplementedError by default, then get overridden in main.dart with the real instances.
- currentUserProvider (StateProvider<AppUser?>): holds the active user; updated on login, profile photo upload, and logout.
- isOfflineModeProvider (StateProvider<bool>): flipped to true/false by spacesProvider's callback.
- spacesProvider (FutureProvider): asynchronously calls repositoryProvider.loadSpaces() and caches the result until invalidated.
- ownerSpacesProvider (FutureProvider.family): takes an ownerId parameter and fetches only that owner's active listings.


---

## 13. lib/screens/auth_screen.dart — Login & Sign-Up Flow

**Why this file exists:** Authenticates users with Firebase Auth and loads/creates their AppUser profile in Firestore.

**How it connects:** Uses FirebaseService and currentUserProvider; navigates to HomeScreen.

### Input Validation & Auth (`lib/screens/auth_screen.dart` L26-L75)

```dart
  Future<void> submit() async {
    final trimmedEmail = email.text.trim();
    final trimmedName = name.text.trim();
    final rawPassword = password.text;

    if (creating && trimmedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name.')),
      );
      return;
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address.')),
      );
      return;
    }
    if (rawPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your password.')),
      );
      return;
    }
    if (creating && rawPassword.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password must be at least 6 characters.'),
        ),
      );
      return;
    }

    // sign up or log in, then load or create the user's firestore profile
    setState(() => loading = true);
    try {
      final service = FirebaseService();
      final credential = creating
          ? await service.signUp(trimmedEmail, rawPassword)
          : await service.signIn(trimmedEmail, rawPassword);

      final user = credential.user;
      if (user == null) {
        throw Exception('No user returned from Firebase.');
      }
      final uid = user.uid;
      AppUser? profile;
      if (creating) {
        profile = AppUser(
          id: uid,
          name: trimmedName,
```

- Checks trimmedName (on sign-up), email contains '@', non-empty password, and password.length >= 6 before calling Firebase.
- Calls service.signUp() when creating == true, or service.signIn() otherwise, and extracts user.uid.

### Profile Sync & Error Handling (`lib/screens/auth_screen.dart` L76-L120)

```dart
          email: trimmedEmail,
          role: role,
        );
        await service.saveUser(profile);
      } else {
        profile = await service.getUser(uid);
        if (profile == null) {
          profile = AppUser(
            id: uid,
            name: (user.displayName?.trim().isNotEmpty ?? false)
                ? user.displayName!.trim()
                : 'SpaceShare user',
            email: trimmedEmail,
            role: UserRole.renter,
          );
          await service.saveUser(profile);
        } else if (profile.id.isEmpty || profile.email.isEmpty || profile.name.isEmpty) {
          profile = profile.copyWith(
            id: profile.id.isEmpty ? uid : profile.id,
            name: profile.name.isEmpty
                ? ((user.displayName?.trim().isNotEmpty ?? false)
                    ? user.displayName!.trim()
                    : 'SpaceShare user')
                : profile.name,
            email: profile.email.isEmpty ? trimmedEmail : profile.email,
          );
          await service.saveUser(profile);
        }
      }
      ref.read(currentUserProvider.notifier).state = profile;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => HomeScreen(user: profile!)),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('[${e.code}] ${e.message ?? 'Authentication failed'}')),
        );
      }
    } on FirebaseException catch (e) {
      final hint = e.code == 'unavailable'
          ? 'Firestore is unreachable (client offline). Ensure Cloud Firestore is created in Firebase Console and not blocked by an ad blocker, firewall, or VPN.'
          : (e.message ?? 'Firebase error');
      if (mounted) {
```

- On sign-up, writes the new AppUser (with chosen UserRole) to Firestore users/{uid}.
- On login, fetches users/{uid}; if missing or incomplete, creates/repairs it automatically.
- Updates currentUserProvider and navigates with pushReplacement to HomeScreen. Catches FirebaseException(code: 'unavailable') to show a helpful offline hint.


---

## 14. lib/screens/home_screen.dart — Role-Based Tab Shell

**Why this file exists:** Separates Renter and Owner experiences using one clean NavigationBar.

**How it connects:** Watches currentUserProvider; renders ExploreScreen/OwnerDashboardScreen, BookingsScreen, and ProfileScreen.

### Role Routing Logic (`lib/screens/home_screen.dart` L22-L46)

```dart
  @override
  Widget build(BuildContext context) {
    // pick the 3 bottom-nav tabs based on whether the account is owner or renter
    final activeUser = ref.watch(currentUserProvider) ?? widget.user;
    final owner = activeUser.role == UserRole.owner;
    final pages = owner
        ? [
            OwnerDashboardScreen(user: activeUser),
            BookingsScreen(user: activeUser),
            ProfileScreen(user: activeUser),
          ]
        : [
            const ExploreScreen(),
            BookingsScreen(user: activeUser),
            ProfileScreen(user: activeUser),
          ];

    return Scaffold(
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: [
          NavigationDestination(icon: Icon(owner ? Icons.dashboard_outlined : Icons.search),
              label: owner ? 'Dashboard' : 'Explore'),
```

- Reads activeUser = ref.watch(currentUserProvider) ?? widget.user.
- If activeUser.role == UserRole.owner, Tab 0 is OwnerDashboardScreen; otherwise Tab 0 is ExploreScreen.
- Tab 1 (BookingsScreen) and Tab 2 (ProfileScreen) adapt automatically to activeUser.role.


---

## 15. lib/screens/explore_screen.dart — Renter Search & Map

**Why this file exists:** Lets renters search, filter, and switch between photo cards and OpenStreetMap pins.

**How it connects:** Watches spacesProvider and isOfflineModeProvider; pushes SpaceDetailsScreen.

### In-Memory Search & Map Pins (`lib/screens/explore_screen.dart` L21-L56)

```dart
  String _searchQuery = '';
  String _categoryFilter = 'all';

  // filter loaded spaces by selected category and search query
  List<Space> _filterSpaces(List<Space> items) {
    final query = _searchQuery.trim().toLowerCase();
    return items.where((space) {
      if (_categoryFilter != 'all' && space.category != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return space.title.toLowerCase().contains(query) ||
          space.city.toLowerCase().contains(query);
    }).toList();
  }

  // render all matching spaces as clickable price pins on openstreetmap
  Widget _buildMap(List<Space> items) {
    final firstCoords = items.first.resolvedCoordinates;
    final markers = items.map((space) {
      final coords = space.resolvedCoordinates;
      return Marker(
        point: LatLng(coords.lat, coords.lng),
        width: 110,
        height: 60,
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpaceDetailsScreen(space: space),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
```

- _filterSpaces() filters the loaded List<Space> by _categoryFilter ('all', 'room', 'venue') and checks if title or city contains _searchQuery. This works identically offline!
- _buildMap() converts each Space into a Marker at resolvedCoordinates with a Navy 'PKR ...' badge that opens SpaceDetailsScreen on tap.

### Offline Banner & Async UI (`lib/screens/explore_screen.dart` L160-L210)

```dart
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesProvider);
    final isOffline = ref.watch(isOfflineModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore spaces'),
        actions: [
          IconButton(
            tooltip: _showMap ? 'Show list' : 'Show map',
            icon: Icon(_showMap ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline)
            MaterialBanner(
              content: const Text('Offline mode — showing saved listings'),
              leading: const Icon(Icons.cloud_off),
              actions: [
                TextButton(
                  onPressed: () => ref.invalidate(spacesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by title or city...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
```

- Watches isOfflineModeProvider to display a MaterialBanner ('Offline mode — showing saved listings') with a Retry button.
- Uses spaces.when(loading:, error:, data:) to handle loading spinners, error messages, and empty states cleanly.


---

## 16. lib/screens/space_details_screen.dart — Listing Details

**Why this file exists:** Shows everything a renter needs before booking: photos, host Trust Score, WhatsApp, unavailable dates, and map.

**How it connects:** Uses SpaceImage, SpaceMap, ExternalLauncher, FirebaseService, BookingLogic; pushes BookingScreen.

### Live Host Card & Red Date Ranges (`lib/screens/space_details_screen.dart` L112-L160)

```dart
            const SizedBox(height: 18),
            Text(space.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${space.city} • ${space.category} • Capacity ${space.capacity}',
                  ),
                ),
                if (space.reviewCount > 0) ...[
                  const Icon(Icons.star, size: 18, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    '${space.averageRating.toStringAsFixed(1)} (${space.reviewCount})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            // fetch live host profile so we can show their latest trust score and avatar
            FutureBuilder<AppUser?>(
              future: FirebaseService().getUser(space.ownerId),
              builder: (context, snapshot) {
                final owner = snapshot.data;
                final ownerName = owner?.name.isNotEmpty == true
                    ? owner!.name
                    : (space.ownerName.isNotEmpty
                        ? space.ownerName
                        : 'SpaceShare Host');
                final trust = owner?.trustScore;
                return Card(
                  child: ListTile(
                    leading: ClipOval(
                      child: SpaceImage(
                        source: owner?.photoUrl ?? '',
                        width: 40,
                        height: 40,
                        fallbackIconSize: 22,
                      ),
                    ),
                    title: Text('Hosted by $ownerName'),
                    subtitle: Text(
                      trust != null
                          ? 'Trust Score: $trust/100'
                          : 'Verified host',
                    ),
                    trailing: const Icon(
```

- FutureBuilder<AppUser?> fetches the owner's latest profile so their current Trust Score and avatar are shown.
- FutureBuilder<List<String>> fetches booked_days, merges them with space.blockedDates, and passes them to BookingLogic.groupDateRanges() to render red range Chips.


---

## 17. lib/screens/booking_screen.dart — Booking Request Form

**Why this file exists:** Collects valid booking dates, checks connectivity, and triggers the atomic double-booking transaction.

**How it connects:** Calls FirebaseService, BookingLogic, NotificationService, and currentUserProvider.

### Disabling Booked Dates & Submitting (`lib/screens/booking_screen.dart` L43-L108)

```dart
      final dates = await FirebaseService().getBookedDates(widget.space.id);
      if (mounted) setState(() => _bookedDates = dates);
    } catch (_) {}
  }

  Future<void> chooseDate(bool isStart) async {
    final unavailable = _unavailableDates;
    var candidate = isStart ? start : end;
    for (var i = 0; i < 365; i++) {
      if (!unavailable.contains(BookingLogic.formatDateKey(candidate))) break;
      candidate = candidate.add(const Duration(days: 1));
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: candidate,
      firstDate: _dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      selectableDayPredicate: (day) =>
          !unavailable.contains(BookingLogic.formatDateKey(day)),
    );
    if (selected != null) {
      setState(() {
        if (isStart) {
          start = _dateOnly(selected);
          if (!end.isAfter(start)) end = start.add(const Duration(days: 1));
        } else if (selected.isAfter(start)) {
          end = _dateOnly(selected);
        }
      });
    }
  }

  // check internet, verify dates are free, and submit booking transaction
  Future<void> submit() async {
    setState(() => sending = true);
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) {
        throw Exception(
          'An internet connection is required to request a booking.',
        );
      }

      final requestedDays = BookingLogic.datesBetween(start, end);
      final blockedConflict = requestedDays.where(
        (d) => widget.space.blockedDates.contains(d),
      );
      if (blockedConflict.isNotEmpty) {
        throw Exception(
          'Selected dates include blocked date ${blockedConflict.first}.',
        );
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Please login again.');

      final currentProfile = ref.read(currentUserProvider);
      final renterName = currentProfile?.name.isNotEmpty == true
          ? currentProfile!.name
          : (user.displayName?.isNotEmpty == true
              ? user.displayName!
              : (user.email ?? 'Renter'));

      final id = const Uuid().v4();
      final booking = Booking(
```

- chooseDate() passes selectableDayPredicate to showDatePicker so already-booked/blocked days cannot even be clicked.
- submit() checks Connectivity().checkConnectivity() (blocking offline requests), verifies no blocked date is in the range, reads renterName from currentUserProvider, calls createBookingWithOverlapCheck(), and fires a local notification.


---

## 18. lib/screens/bookings_screen.dart — Real-Time Bookings & Reviews

**Why this file exists:** Provides live status tracking, owner approval/confirmation, renter cancellation, and mutual reviews.

**How it connects:** Streams Firestore bookings collection; calls FirebaseService and NotificationService.

### Status Updates & Review Dialog (`lib/screens/bookings_screen.dart` L16-L65)

```dart
    Booking booking,
    BookingStatus nextStatus,
  ) async {
    try {
      final service = FirebaseService();
      await service.updateBookingStatus(booking.id, nextStatus);
      if (nextStatus == BookingStatus.rejected ||
          nextStatus == BookingStatus.cancelled) {
        await service.releaseBookingDates(
          booking.spaceId,
          booking.startDate,
          booking.endDate,
        );
      }
      await NotificationService.showBookingAlert(
        'Booking ${nextStatus.name.toUpperCase()}',
        '${booking.spaceTitle} is now ${nextStatus.name}.',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update booking: $e')),
        );
      }
    }
  }

  // open 1-5 star review dialog and recalculate trust score on submit
  Future<void> _openReviewDialog(BuildContext context, Booking booking) async {
    int rating = 5;
    final comment = TextEditingController();
    final isOwner = user.role == UserRole.owner;
    final targetUserId = isOwner ? booking.renterId : booking.ownerId;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Leave a review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
```

- _updateStatus() updates booking status in Firestore; if rejected or cancelled, calls releaseBookingDates() to free the locked days for other renters.
- _openReviewDialog() shows a 1-5 star picker and calls submitReview() with deterministic ID '{bookingId}_{userId}'.

### Real-Time Stream & Newest-First Sort (`lib/screens/bookings_screen.dart` L200-L232)

```dart
          FilledButton.tonal(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.completed),
            child: const Text('Mark completed'),
          ),
        );
      }
    } else {
      if (booking.status == BookingStatus.pending ||
          booking.status == BookingStatus.approved) {
        buttons.add(
          TextButton(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.cancelled),
            child: const Text('Cancel booking'),
          ),
        );
      }
    }

    if (BookingLogic.canReview(booking.status)) {
      buttons.add(
        OutlinedButton.icon(
          onPressed: () => _openReviewDialog(context, booking),
          icon: const Icon(Icons.star_outline, size: 18),
          label: const Text('Leave review'),
        ),
      );
    }

    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
```

- StreamBuilder listens to .where(field, isEqualTo: user.id).snapshots() where field is 'ownerId' or 'renterId'.
- Sorts bookings in Dart by (a.createdAt ?? a.startDate) descending so the newest booking request is always at the top.


---

## 19. lib/screens/owner_dashboard_screen.dart — Owner Home

**Why this file exists:** Gives owners quick access to create new listings and edit their existing active spaces.

**How it connects:** Watches ownerSpacesProvider(user.id); opens ManageListingScreen.

### Listing Owner Spaces (`lib/screens/owner_dashboard_screen.dart` L15-L65)

```dart
    // watch active listings belonging to this owner
    final ownerSpaces = ref.watch(ownerSpacesProvider(user.id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(ownerSpacesProvider(user.id)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome, ${user.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text('Manage your spaces and booking requests.'),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_home_work),
              title: const Text('Create a listing'),
              subtitle: const Text('Add a room or event venue'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ManageListingScreen(user: user),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Your listings',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ownerSpaces.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load your listings: $e'),
            data: (items) {
```

- Watches ownerSpacesProvider(user.id) and uses .when() to show loading, error, empty card, or a list of owner spaces.
- Tapping any space opens ManageListingScreen(user: user, existingSpace: space) in edit mode.


---

## 20. lib/screens/manage_listing_screen.dart — Listing CRUD & Pinning

**Why this file exists:** Handles both creating new listings and editing/archiving existing ones.

**How it connects:** Uses ImagePicker, Geolocator, SpaceMap, FirebaseService, ExternalLauncher; invalidates spacesProvider & ownerSpacesProvider.

### Mandatory Validation & Save (`lib/screens/manage_listing_screen.dart` L126-L175)

```dart
      _mapController.move(next, 15);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  // validate all required listing fields, upload photos, and save to firestore
  Future<void> save() async {
    final parsedPrice = double.tryParse(price.text.trim());
    final parsedCapacity = int.tryParse(capacity.text.trim());
    final normalizedPhone =
        ExternalLauncher.normalizePhoneForWhatsApp(contactPhone.text.trim());

    String? error;
    if (_existingImageUrls.isEmpty && _newImages.isEmpty) {
      error = 'Please add at least one photo of your space.';
    } else if (title.text.trim().isEmpty) {
      error = 'Please enter a listing title.';
    } else if (description.text.trim().isEmpty) {
      error = 'Please enter a description.';
    } else if (city.text.trim().isEmpty) {
      error = 'Please enter a city.';
    } else if (address.text.trim().isEmpty) {
      error = 'Please enter the street address.';
    } else if (normalizedPhone.length < 10) {
      error = 'Please enter a valid contact / WhatsApp number (at least 10 digits).';
    } else if (parsedPrice == null || parsedPrice <= 0) {
      error = 'Please enter a valid price per day (PKR).';
    } else if (parsedCapacity == null || parsedCapacity < 1) {
      error = 'Please enter a capacity of at least 1.';
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    final validPrice = parsedPrice!;
    final validCapacity = parsedCapacity!;

    setState(() => saving = true);
    try {
```

- Enforces at least 1 photo, non-empty title, description, city, address, 10+ digit phone, positive price/day, and capacity >= 1.
- Uploads new photos via uploadSpaceImages(), saves the Space to Firestore, and invalidates both spacesProvider and ownerSpacesProvider so Explore and Dashboard update immediately.


---

## 21. lib/screens/profile_screen.dart — Avatar, Trust Score & Logout

**Why this file exists:** Displays user identity, Trust Score, fixed Account type, and handles profile picture upload + sign out.

**How it connects:** Watches/updates currentUserProvider; calls FirebaseService and FirebaseAuth.

### Profile Photo & Logout (`lib/screens/profile_screen.dart` L22-L50)

```dart

  // let the user pick a new profile photo from gallery and save it to firestore
  Future<void> _pickProfilePhoto(AppUser currentUser) async {
    if (_uploadingPhoto) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 70,
    );
    if (picked == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final service = FirebaseService();
      final photoUrl = await service.uploadProfileImage(currentUser.id, picked);
      final updatedUser = currentUser.copyWith(photoUrl: photoUrl);
      await service.saveUser(updatedUser);
      ref.read(currentUserProvider.notifier).state = updatedUser;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile picture updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update photo: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
```

- _pickProfilePhoto() opens gallery, uploads via uploadProfileImage(), saves updated AppUser to Firestore, and updates currentUserProvider so the UI refreshes immediately.
- Logout signs out of FirebaseAuth, clears currentUserProvider, invalidates ownerSpacesProvider, and resets navigation to AuthScreen.


---

## 22. MainActivity.kt — Native Android Launcher

**Why this file exists:** Receives MethodChannel calls from ExternalLauncher to open WhatsApp or Google Maps on Android.

**How it connects:** Invoked by lib/core/external_launcher.dart.

### MethodChannel Handler (`android/app/src/main/kotlin/com/ahsan/spaceshare/MainActivity.kt` L9-L31)

```dart
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.ahsan.spaceshare/launcher",
        ).setMethodCallHandler { call, result ->
            if (call.method == "openUrl") {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.error("INVALID_URL", "URL is empty", null)
                    return@setMethodCallHandler
                }
                try {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                    startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("LAUNCH_FAILED", e.message, null)
                }
            } else {
                result.notImplemented()
            }
```

- Registers 'com.ahsan.spaceshare/launcher'. When Dart calls invokeMethod('openUrl', {'url': url}), Kotlin creates an Android Intent(Intent.ACTION_VIEW, Uri.parse(url)) and launches it via startActivity().


---

## 23. Unit Tests (test/booking_logic_test.dart & models_and_launcher_test.dart)

**Why this file exists:** Proves that core business rules, model parsing, and phone formatting work reliably without needing Firebase.

**How it connects:** Tests BookingLogic, AppUser, Space, Booking, and ExternalLauncher.

### Example Unit Tests (`test/booking_logic_test.dart` L50-L88)

```dart
        6000,
      );

      expect(
        BookingLogic.calculateTotal(
          sampleSpace,
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 10),
        ),
        3000,
      );
    });

    test('datesBetween returns formatted YYYY-MM-DD lock keys', () {
      final keys = BookingLogic.datesBetween(
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 13),
      );
      expect(keys, ['2026-12-10', '2026-12-11', '2026-12-12']);
    });

    test('groupDateRanges merges consecutive dates and keeps single days', () {
      final ranges = BookingLogic.groupDateRanges([
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
        '2026-12-15',
      ]);
      expect(ranges, ['2026-12-10 → 2026-12-12', '2026-12-15']);
    });

    test('canReview is true for confirmed and completed bookings', () {
      expect(BookingLogic.canReview(BookingStatus.completed), isTrue);
      expect(BookingLogic.canReview(BookingStatus.confirmed), isTrue);
      expect(BookingLogic.canReview(BookingStatus.pending), isFalse);
    });

    test('calculateTrustScore clamps within 0..100', () {
      expect(BookingLogic.calculateTrustScore(50, 5), 58);
```

- Tests datesBetween() output format, groupDateRanges() merging consecutive days, canReview() for confirmed/completed, and calculateTrustScore() clamping between 0 and 100.
