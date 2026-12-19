import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/firebase_service.dart';
import '../data/notification_service.dart';
import '../domain/booking_logic.dart';
import '../domain/models.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  String _filter = 'all'; // all, active, completed, closed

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
    final isOwner = widget.user.role == UserRole.owner;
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
          id: '${booking.id}_${widget.user.id}',
          bookingId: booking.id,
          spaceId: booking.spaceId,
          reviewerId: widget.user.id,
          targetUserId: targetUserId,
          rating: rating,
          comment: comment.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted & Trust Score updated.'),
          ),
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

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return Colors.orange;
      case BookingStatus.approved:
        return Colors.blue;
      case BookingStatus.confirmed:
        return Colors.green;
      case BookingStatus.completed:
        return Colors.teal;
      case BookingStatus.rejected:
      case BookingStatus.cancelled:
        return Colors.red;
    }
  }

  String _statusHint(BookingStatus status, bool isOwner) {
    switch (status) {
      case BookingStatus.pending:
        return isOwner
            ? 'Waiting for your approval'
            : 'Waiting for owner approval';
      case BookingStatus.approved:
        return isOwner
            ? 'Approved — mark paid & confirm when renter pays'
            : 'Approved by owner — pay cash on arrival';
      case BookingStatus.confirmed:
        return 'Confirmed & paid';
      case BookingStatus.completed:
        return 'Stay/event completed';
      case BookingStatus.rejected:
        return 'Declined by owner';
      case BookingStatus.cancelled:
        return 'Booking cancelled';
    }
  }

  bool _matchesFilter(BookingStatus status) {
    switch (_filter) {
      case 'active':
        return status == BookingStatus.pending ||
            status == BookingStatus.approved ||
            status == BookingStatus.confirmed;
      case 'completed':
        return status == BookingStatus.completed;
      case 'closed':
        return status == BookingStatus.rejected ||
            status == BookingStatus.cancelled;
      case 'all':
      default:
        return true;
    }
  }

  Widget _buildActions(BuildContext context, Booking booking, bool isOwner) {
    final buttons = <Widget>[];

    if (isOwner) {
      if (booking.status == BookingStatus.pending) {
        buttons.addAll([
          FilledButton.tonal(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.approved),
            child: const Text('Approve'),
          ),
          TextButton(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.rejected),
            child: const Text('Reject'),
          ),
        ]);
      } else if (booking.status == BookingStatus.approved) {
        buttons.addAll([
          FilledButton(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.confirmed),
            child: const Text('Mark paid & confirm'),
          ),
          TextButton(
            onPressed: () =>
                _updateStatus(context, booking, BookingStatus.cancelled),
            child: const Text('Cancel'),
          ),
        ]);
      } else if (booking.status == BookingStatus.confirmed) {
        buttons.add(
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
      child: Wrap(spacing: 8, runSpacing: 6, children: buttons),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.user.role == UserRole.owner;
    final field = isOwner ? 'ownerId' : 'renterId';

    return Scaffold(
      appBar: AppBar(title: const Text('Bookings')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Active'),
                  selected: _filter == 'active',
                  onSelected: (_) => setState(() => _filter = 'active'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Completed'),
                  selected: _filter == 'completed',
                  onSelected: (_) => setState(() => _filter = 'completed'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Cancelled / Rejected'),
                  selected: _filter == 'closed',
                  onSelected: (_) => setState(() => _filter = 'closed'),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('bookings')
                  .where(field, isEqualTo: widget.user.id)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allBookings = snapshot.data!.docs
                    .map((d) => Booking.fromMap(d.data(), docId: d.id))
                    .toList();
                final items = allBookings
                    .where((b) => _matchesFilter(b.status))
                    .toList();

                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      allBookings.isEmpty
                          ? 'No bookings yet.'
                          : 'No bookings in this filter.',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final booking = items[index];
                    final statusColor = _statusColor(booking.status);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: FutureBuilder<AppUser?>(
                          future: isOwner && booking.renterName.isEmpty
                              ? FirebaseService().getUser(booking.renterId)
                              : null,
                          builder: (context, userSnap) {
                            final requesterName = booking.renterName.isNotEmpty
                                ? booking.renterName
                                : (userSnap.data?.name.isNotEmpty == true
                                    ? userSnap.data!.name
                                    : userSnap.data?.email ?? 'Renter');

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        booking.spaceTitle.isEmpty
                                            ? 'Space booking'
                                            : booking.spaceTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        booking.status.name.toUpperCase(),
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (isOwner)
                                  Text('Requested by: $requesterName'),
                                Text(
                                  'Dates: ${BookingLogic.formatDateKey(booking.startDate)} → '
                                  '${BookingLogic.formatDateKey(booking.endDate)}',
                                ),
                                Text(
                                  'Total: PKR ${booking.totalPrice.toStringAsFixed(0)}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _statusHint(booking.status, isOwner),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: statusColor),
                                ),
                                if (booking.note.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Note: ${booking.note}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                _buildActions(context, booking, isOwner),
                              ],
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
