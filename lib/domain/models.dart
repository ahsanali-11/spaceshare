enum UserRole { renter, owner, admin }

enum BookingStatus {
  pending,
  approved,
  confirmed,
  completed,
  rejected,
  cancelled,
}

// Firebase handles sign-in. This profile holds the details we display in the app.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.trustScore = 50,
    this.profileImageUrl = '',
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final int trustScore;
  final String profileImageUrl;

  // Keep the original profile intact when changing one field, such as the photo.
  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    int? trustScore,
    String? profileImageUrl,
  }) =>
      AppUser(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
        role: role ?? this.role,
        trustScore: trustScore ?? this.trustScore,
        profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'trustScore': trustScore,
        if (profileImageUrl.isNotEmpty) 'profileImageUrl': profileImageUrl,
      };

  // Turn Firestore fields back into a profile. Older accounts may be missing some fields.
  factory AppUser.fromMap(Map<String, dynamic> map, {String? docId}) => AppUser(
        id: (map['id'] as String?) ?? docId ?? '',
        name: (map['name'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        role: UserRole.values.firstWhere(
          (r) => r.name == map['role'],
          orElse: () => UserRole.renter,
        ),
        trustScore: (map['trustScore'] as num? ?? 50).toInt(),
// Ignore legacy photoUrl values after the profile photo reset.
        profileImageUrl: map['profileImageUrl'] as String? ?? '',
      );
}

// Rooms and venues share the same fields, so both use the same booking flow.
class Space {
  const Space({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.category,
    required this.city,
    required this.price,
    required this.capacity,
    this.imageUrl = '',
    this.imageUrls = const [],
    this.isArchived = false,
    this.latitude,
    this.longitude,
    this.rules = '',
    this.blockedDates = const [],
    this.address = '',
    this.contactPhone = '',
    this.ownerName = '',
    this.averageRating = 0,
    this.reviewCount = 0,
  });

  final String id;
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

  /// Returns saved coordinates, or a default city center if none were saved.
  ({double lat, double lng}) get resolvedCoordinates {
    if (latitude != null && longitude != null) {
      return (lat: latitude!, lng: longitude!);
    }
    switch (city.trim().toLowerCase()) {
      case 'lahore':
        return (lat: 31.5204, lng: 74.3587);
      case 'karachi':
        return (lat: 24.8607, lng: 67.0011);
      case 'rawalpindi':
        return (lat: 33.5651, lng: 73.0169);
      case 'peshawar':
        return (lat: 34.0151, lng: 71.5249);
      case 'islamabad':
      default:
        return (lat: 33.6844, lng: 73.0479);
    }
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'description': description,
        'category': category,
        'city': city,
        'price': price,
        'capacity': capacity,
        'imageUrl': imageUrl.isNotEmpty
            ? imageUrl
            : (imageUrls.isNotEmpty ? imageUrls.first : ''),
        'imageUrls': imageUrls,
        'isArchived': isArchived,
        'latitude': latitude,
        'longitude': longitude,
        'rules': rules,
        'blockedDates': blockedDates,
        'address': address,
        'contactPhone': contactPhone,
        'ownerName': ownerName,
        'averageRating': averageRating,
        'reviewCount': reviewCount,
      };

  factory Space.fromMap(Map<String, dynamic> map, {String? docId}) => Space(
        id: (map['id'] as String?) ?? docId ?? '',
        ownerId: (map['ownerId'] as String?) ?? '',
        title: (map['title'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'room',
        city: (map['city'] as String?) ?? '',
        price: (map['price'] as num? ?? 0).toDouble(),
        capacity: (map['capacity'] as num? ?? 1).toInt(),
        imageUrl: (map['imageUrl'] as String?) ?? '',
        imageUrls: (map['imageUrls'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const [],
        isArchived: (map['isArchived'] as bool?) ?? false,
        latitude: (map['latitude'] as num?)?.toDouble(),
        longitude: (map['longitude'] as num?)?.toDouble(),
        rules: (map['rules'] as String?) ?? '',
        blockedDates: (map['blockedDates'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        address: (map['address'] as String?) ?? '',
        contactPhone: (map['contactPhone'] as String?) ?? '',
        ownerName: (map['ownerName'] as String?) ?? '',
        averageRating: (map['averageRating'] as num? ?? 0).toDouble(),
        reviewCount: (map['reviewCount'] as num? ?? 0).toInt(),
      );
}

// The reviewer writes the rating and the target user receives it.
class Review {
  const Review({
    required this.id,
    required this.bookingId,
    required this.spaceId,
    required this.reviewerId,
    required this.targetUserId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String bookingId;
  final String spaceId;
  final String reviewerId;
  final String targetUserId;
  final int rating;
  final String comment;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'bookingId': bookingId,
        'spaceId': spaceId,
        'reviewerId': reviewerId,
        'targetUserId': targetUserId,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory Review.fromMap(Map<String, dynamic> map, {String? docId}) => Review(
        id: (map['id'] as String?) ?? docId ?? '',
        bookingId: (map['bookingId'] as String?) ?? '',
        spaceId: (map['spaceId'] as String?) ?? '',
        reviewerId: (map['reviewerId'] as String?) ?? '',
        targetUserId: (map['targetUserId'] as String?) ?? '',
        rating: (map['rating'] as num? ?? 5).toInt(),
        comment: (map['comment'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}

// A booking links a space with its renter and owner for a specific stay.
class Booking {
  const Booking({
    required this.id,
    required this.spaceId,
    required this.spaceTitle,
    required this.renterId,
    required this.ownerId,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.status,
    this.note = '',
    this.renterName = '',
    this.createdAt,
  });

  final String id;
  final String spaceId;
  final String spaceTitle;
  final String renterId;
  final String ownerId;
  final DateTime startDate;
  final DateTime endDate;
  final double totalPrice;
  final BookingStatus status;
  final String note;
  final String renterName;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'spaceId': spaceId,
        'spaceTitle': spaceTitle,
        'renterId': renterId,
        'ownerId': ownerId,
        'startDate': startDate.toUtc().toIso8601String(),
        'endDate': endDate.toUtc().toIso8601String(),
        'totalPrice': totalPrice,
        'status': status.name,
        'note': note,
        'renterName': renterName,
        if (createdAt != null)
          'createdAt': createdAt!.toUtc().toIso8601String(),
      };

  factory Booking.fromMap(Map<String, dynamic> map, {String? docId}) => Booking(
        id: (map['id'] as String?) ?? docId ?? '',
        spaceId: (map['spaceId'] as String?) ?? '',
        spaceTitle: (map['spaceTitle'] as String?) ?? '',
        renterId: (map['renterId'] as String?) ?? '',
        ownerId: (map['ownerId'] as String?) ?? '',
        startDate: DateTime.tryParse((map['startDate'] as String?) ?? '') ??
            DateTime.now(),
        endDate: DateTime.tryParse((map['endDate'] as String?) ?? '') ??
            DateTime.now(),
        totalPrice: (map['totalPrice'] as num? ?? 0).toDouble(),
        status: BookingStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => BookingStatus.pending,
        ),
        note: (map['note'] as String?) ?? '',
        renterName: (map['renterName'] as String?) ?? '',
        createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? ''),
      );
}
