import 'package:flutter_test/flutter_test.dart';
import 'package:spaceshare/core/external_launcher.dart';
import 'package:spaceshare/domain/models.dart';

void main() {
  test('legacy photos stay hidden and newly uploaded photos persist', () {
    final user = AppUser.fromMap({'photoUrl': 'old.jpg'});
    expect(user.profileImageUrl, isEmpty);
    final updated = user.copyWith(profileImageUrl: 'new.jpg');
    expect(AppUser.fromMap(updated.toMap()).profileImageUrl, 'new.jpg');
  });
  group('Models null-safety & serialization', () {
    test('AppUser.fromMap handles missing id and numeric trustScore', () {
      final user = AppUser.fromMap({
        'name': 'Ahsan',
        'email': 'ahsan@example.com',
        'role': 'owner',
        'trustScore': 75.0,
      }, docId: 'uid-123');

      expect(user.id, 'uid-123');
      expect(user.name, 'Ahsan');
      expect(user.role, UserRole.owner);
      expect(user.trustScore, 75);
    });

    test('Space.fromMap and toMap preserve address, phone, and imageUrls', () {
      const space = Space(
        id: 'sp-1',
        ownerId: 'own-1',
        title: 'Garden Venue',
        description: 'Spacious lawn',
        category: 'venue',
        city: 'Islamabad',
        price: 15000,
        capacity: 120,
        imageUrls: ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
        address: 'Plot 5, Sector F-8/3',
        contactPhone: '03001234567',
      );

      final roundTrip = Space.fromMap(
        Map<String, dynamic>.from(space.toMap()),
      );

      expect(roundTrip.imageUrl, 'https://example.com/1.jpg');
      expect(roundTrip.allImages.length, 2);
      expect(roundTrip.address, 'Plot 5, Sector F-8/3');
      expect(roundTrip.contactPhone, '03001234567');
    });

    test('Booking.fromMap safely handles missing fields and invalid dates', () {
      final booking = Booking.fromMap({
        'spaceId': 'sp-1',
        'renterId': 'ren-1',
        'ownerId': 'own-1',
        'totalPrice': 6000,
        'status': 'confirmed',
      }, docId: 'bk-9');

      expect(booking.id, 'bk-9');
      expect(booking.status, BookingStatus.confirmed);
      expect(booking.totalPrice, 6000.0);
    });
  });

  group('ExternalLauncher', () {
    test('normalizePhoneForWhatsApp formats local and international numbers',
        () {
      expect(ExternalLauncher.normalizePhoneForWhatsApp('0300-1234567'),
          '923001234567');
      expect(ExternalLauncher.normalizePhoneForWhatsApp('+92 300 1234567'),
          '923001234567');
      expect(ExternalLauncher.normalizePhoneForWhatsApp('00923001234567'),
          '923001234567');
    });
  });
}
