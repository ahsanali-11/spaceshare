import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/firebase_service.dart';
import '../data/notification_service.dart';
import '../domain/booking_logic.dart';
import '../domain/models.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key, required this.user});
  final AppUser user;

  Future<void> _updateStatus(
    BuildContext context,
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
                    ),
                    onPressed: () => setDialogState(() => rating = star),
                  );
                }),
              ),
              TextField(
                controller: comment,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true) {
      comment.dispose();
      return;
    }

    try {
      await FirebaseService().submitReview(
        Review(
          id: '${booking.id}_${user.id}',
          bookingId: booking.id,
          spaceId: booking.spaceId,
          reviewerId: user.id,
          targetUserId: targetUserId,
          rating: rating,
          comment: comment.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review submitted & Trust Score updated.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit review: $e')),
        );
      }
    } finally {
      comment.dispose();
    }
  }

  List<PopupMenuEntry<String>> _menuActions(
    BookingStatus status,
    bool isOwner,
  ) {
    if (isOwner) {
      switch (status) {
        case BookingStatus.pending:
          return const [
            PopupMenuItem(value: 'approved', child: Text('Approve')),
            PopupMenuItem(value: 'rejected', child: Text('Reject')),
          ];
        case BookingStatus.approved:
          return const [
            PopupMenuItem(
              value: 'confirmed',
              child: Text('Mark paid & confirm'),
            ),
            PopupMenuItem(value: 'cancelled', child: Text('Cancel')),
          ];
        case BookingStatus.confirmed:
          return const [
            PopupMenuItem(value: 'completed', child: Text('Mark completed')),
          ];
        default:
          return const [];
      }
    } else {
      if (status == BookingStatus.pending || status == BookingStatus.approved) {
        return const [
          PopupMenuItem(value: 'cancelled', child: Text('Cancel booking')),
        ];
      }
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = user.role == UserRole.owner;
    final field = isOwner ? 'ownerId' : 'renterId';

    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where(field, isEqualTo: user.id)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No bookings yet.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final booking = Booking.fromMap(doc.data(), docId: doc.id);
              final actions = _menuActions(booking.status, isOwner);
              final canReview = BookingLogic.canReview(booking.status);

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(booking.spaceTitle.isEmpty
                      ? 'Space booking'
                      : booking.spaceTitle),
                  subtitle: Text(
                    '${BookingLogic.formatDateKey(booking.startDate)} → '
                    '${BookingLogic.formatDateKey(booking.endDate)}\n'
                    'PKR ${booking.totalPrice.toStringAsFixed(0)} • '
                    'Status: ${booking.status.name.toUpperCase()}',
                  ),
                  isThreeLine: true,
                  trailing: canReview
                      ? TextButton(
                          onPressed: () => _openReviewDialog(context, booking),
                          child: const Text('Review'),
                        )
                      : (actions.isNotEmpty
                          ? PopupMenuButton<String>(
                              onSelected: (value) {
                                final next = BookingStatus.values.firstWhere(
                                  (s) => s.name == value,
                                );
                                _updateStatus(context, booking, next);
                              },
                              itemBuilder: (_) => actions,
                            )
                          : null),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
